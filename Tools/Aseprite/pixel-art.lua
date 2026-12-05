-- Aseprite batch conversion. Composite the visible frame without editing the original.
local p = app.params
local src = assert(app.open(p.input), "Cannot open image")
local sw, sh = src.width, src.height
if p.mode == "inspect_sprite" then
  print(("WTH:{\"width\":%d,\"height\":%d,\"frames\":%d,\"layers\":%d}"):format(sw, sh, #src.frames, #src.layers))
  return
end
assert(#src.frames == 1, "Export a single frame first. Animated files are not flattened.")
local w = tonumber(p.width)
local h = math.max(1, math.floor(sh*w/sw + 0.5))
assert(w <= sw and h <= 2048 and w*h <= 1048576, "Choose a smaller pixel width")
local limit = tonumber(p.colors)
local dither, regionDither, bloom = tonumber(p.dither), tonumber(p.regionDither), tonumber(p.bloom)
local pc = app.pixelColor
local function composite(sprite)
  local image = Image(sw, sh, ColorMode.RGB)
  image:drawSprite(sprite, 1)
  return image
end
local source = composite(src)
local mask,polygon
if p.mask then
  local m = assert(app.open(p.mask), "Cannot open mask")
  assert(m.width == sw and m.height == sh, "Region mask must match source size")
  mask = composite(m)
elseif p.polygon then
  polygon = {}
  for x,y in p.polygon:gmatch("([^,|]+),([^,|]+)") do
    polygon[#polygon+1] = {tonumber(x)*w,tonumber(y)*h}
  end
end

local function inPolygon(x,y)
  local inside,prev=false,polygon[#polygon]
  for _,pt in ipairs(polygon) do
    if (pt[2]>y) ~= (prev[2]>y) and x < (prev[1]-pt[1])*(y-pt[2])/(prev[2]-pt[2])+pt[1] then
      inside=not inside
    end
    prev=pt
  end
  return inside
end

-- Average in premultiplied alpha so hidden RGB does not bleed into the outline.
local function sample(x,y)
  local x0,x1 = x*sw//w, (x+1)*sw//w
  local y0,y1 = y*sh//h, (y+1)*sh//h
  local r,g,b,a,coverage = 0,0,0,0,0
  for j=y0,y1-1 do
    for i=x0,x1-1 do
      local v = source:getPixel(i,j)
      local alpha = pc.rgbaA(v)
      r,g,b,a = r+pc.rgbaR(v)*alpha, g+pc.rgbaG(v)*alpha, b+pc.rgbaB(v)*alpha, a+alpha
      if mask then
        local z = mask:getPixel(i,j)
        coverage = coverage + pc.rgbaR(z)*pc.rgbaA(z)/65025
      end
    end
  end
  local n = (x1-x0)*(y1-y0)
  if a < n*128 then return false end
  if polygon and inPolygon(x+0.5,y+0.5) then coverage=n end
  return {r/a,g/a,b/a, dither+(regionDither-dither)*coverage/n}
end
local pixels, lights = {}, {}
for y=0,h-1 do
  for x=0,w-1 do
    local i = y*w+x+1
    local c = sample(x,y)
    pixels[i] = c
    if c and bloom>0 then
      local weight = math.max(0,(0.2126*c[1]+0.7152*c[2]+0.0722*c[3]-180)/75)
      if weight>0 then lights[i]={c[1]*weight,c[2]*weight,c[3]*weight} end
    end
  end
end
-- Spread bright pixels on the target grid, before quantization. Keep the silhouette.
local kernel = {1,4,6,4,1}
for i,light in pairs(lights) do
  local x,y=(i-1)%w,(i-1)//w
  for dy=math.max(-2,-y), math.min(2,h-1-y) do
    for dx=math.max(-2,-x), math.min(2,w-1-x) do
      local c=pixels[i+dy*w+dx]
      if c then
        local a=bloom*kernel[dx+3]*kernel[dy+3]/256
        for k=1,3 do c[k]=math.min(255,c[k]+light[k]*a) end
      end
    end
  end
end

-- Weighted median cut for images without an approved project palette.
local function box(colors)
  local lo,hi,total={255,255,255},{0,0,0},0
  for _,c in ipairs(colors) do
    total=total+c[4]
    for k=1,3 do lo[k]=math.min(lo[k],c[k]); hi[k]=math.max(hi[k],c[k]) end
  end
  local axis,span=1,0
  for k=1,3 do
    if hi[k]-lo[k]>span then axis,span=k,hi[k]-lo[k] end
  end
  return {list=colors,axis=axis,weight=total,score=span*math.sqrt(total)}
end
local function autoPalette()
  local bins,colors={},{}
  for _,c in ipairs(pixels) do
    if c then
      local key=(c[1]//8)*1024+(c[2]//8)*32+c[3]//8
      local v=bins[key]
      if not v then
        v={0,0,0,0,key}
        bins[key]=v
        colors[#colors+1]=v
      end
      for k=1,3 do v[k]=v[k]+c[k] end
      v[4]=v[4]+1
    end
  end
  assert(#colors>0,"No opaque pixels at this size")
  for _,v in ipairs(colors) do for k=1,3 do v[k]=v[k]/v[4] end end
  local boxes={box(colors)}
  while #boxes<limit do
    local pick
    for j,v in ipairs(boxes) do
      if v.score>0 and (not pick or v.score>boxes[pick].score) then pick=j end
    end
    if not pick then break end
    local q=boxes[pick]
    local a=q.axis
    table.sort(q.list,function(u,v) if u[a]==v[a] then return u[5]<v[5] end return u[a]<v[a] end)
    local cut,n=0,0
    repeat
      cut=cut+1
      n=n+q.list[cut][4]
    until n>=q.weight/2 or cut==#q.list-1
    local left,right={},{}
    for j,v in ipairs(q.list) do
      local group=j<=cut and left or right
      group[#group+1]=v
    end
    boxes[pick],boxes[#boxes+1]=box(left),box(right)
  end
  local palette={}
  for _,q in ipairs(boxes) do
    local v={0,0,0}
    for _,c in ipairs(q.list) do for k=1,3 do v[k]=v[k]+c[k]*c[4] end end
    for k=1,3 do v[k]=math.floor(v[k]/q.weight+0.5) end
    palette[#palette+1]=v
  end
  return palette
end

local colors={}
if p.ramps then
  for ramp in p.ramps:gmatch("[^|]+") do
    local first=#colors+1
    for hex in ramp:gmatch("#(%x%x%x%x%x%x)") do
      local v=tonumber(hex,16)
      colors[#colors+1]={v>>16,(v>>8)&255,v&255,first}
    end
  end
else
  colors=autoPalette()
end
assert(#colors>0 and #colors<=limit, "Invalid palette")
local bayer={0,8,2,10, 12,4,14,6, 3,11,1,9, 15,7,13,5}
local function index(c,x,y)
  local best,second,d1,d2=0,0,math.huge,math.huge
  for j,v in ipairs(colors) do
    local r,g,b=c[1]-v[1],c[2]-v[2],c[3]-v[3]
    local d=2*r*r+4*g*g+b*b
    if d<d1 then second,d2,best,d1=best,d1,j,d
    elseif d<d2 then second,d2=j,d end
  end
  if d1==0 or c[4]==0 then return best end
  local a=colors[best]
  local function mix(j)
    local b=colors[j]
    if not b or a[4]~=b[4] then return 0 end
    local r,g,bl=b[1]-a[1],b[2]-a[2],b[3]-a[3]
    local norm=2*r*r+4*g*g+bl*bl
    if norm==0 then return 0 end
    return (2*r*(c[1]-a[1])+4*g*(c[2]-a[2])+bl*(c[3]-a[3]))/norm
  end
  if a[4] then second=mix(best-1)>mix(best+1) and best-1 or best+1 end
  local t=(bayer[(y%4)*4+x%4+1]+0.5)/16
  if mix(second)*c[4]>t then return second end
  return best
end

local out=Sprite(w,h,ColorMode.INDEXED)
local palette=Palette(#colors+1)
palette:setColor(0,Color{r=0,g=0,b=0,a=0})
for j,c in ipairs(colors) do palette:setColor(j,Color{r=c[1],g=c[2],b=c[3],a=255}) end
out:setPalette(palette)
out.transparentColor=0
out.layers[1].name="Pixels"
local result=Image(out.spec)
local used,count={},0
for i,c in ipairs(pixels) do
  if c then
    local x,y=(i-1)%w,(i-1)//w
    local k=index(c,x,y)
    result:drawPixel(x,y,k)
    if not used[k] then used[k]=true; count=count+1 end
  end
end
assert(count>0,"No opaque pixels at this size")
out.cels[1].image=result
out:saveAs(app.fs.joinPath(p.out,"pixel.aseprite"))
out:saveCopyAs(app.fs.joinPath(p.out,"pixel.png"))
print(("WTH:{\"width\":%d,\"height\":%d,\"opaqueColors\":%d,\"paletteSize\":%d,\"regionApplied\":%s}"):format(w,h,count,#colors,tostring(mask~=nil or polygon~=nil)))
