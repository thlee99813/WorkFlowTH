// Local stdio adapter. Only the bundled batch script can run.
import { execFileSync } from 'node:child_process';
import { existsSync, realpathSync, statSync, mkdtempSync } from 'node:fs';
import { createInterface } from 'node:readline';
import { dirname, join, relative, isAbsolute, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const exe = process.argv[2] || process.env.ASEPRITE_PATH;
const script = join(dirname(fileURLToPath(import.meta.url)), 'pixel-art.lua');
const fields = {
  project: {type:'string', description:'Absolute workspace root containing WorkFlowTH. Unity is optional.'},
  input: {type:'string', description:'Project-relative PNG, JPG, ASE or ASEPRITE file.'}
};
const unit = (value, description) => ({type:'number', minimum:0, maximum:1, default:value, description});
const options = {
  width: {type:'integer', minimum:1, maximum:2048, description:'Target pixel width. Preserve aspect ratio. No upscaling.'},
  colors: {type:'integer', minimum:2, maximum:255, default:255, description:'Opaque color budget. Reserve one index for transparency. Use the requested or project limit.'},
  ramps: {type:'array', minItems:1, items:{type:'array', minItems:1, items:{type:'string',pattern:'^#[0-9A-Fa-f]{6}$'}},
    description:'Optional fixed ramps of #RRGGBB, dark to light. Dither only between neighbors in a ramp.'},
  dither: unit(0,'Optional 4x4 Bayer strength. Zero disables.'),
  regionMask: {type:'string',description:'Optional project-relative grayscale PNG at input size. White selects regionDither, black or transparent keeps dither. Gray blends them.'},
  regionPolygon: {type:'array',minItems:3,maxItems:128,items:{type:'array',minItems:2,maxItems:2,
    items:{type:'number',minimum:0,maximum:1}},description:'Optional region outline as normalized [x,y] points from top left. Use instead of regionMask.'},
  regionDither: unit(0,'Dither strength inside regionMask or regionPolygon. Set below or above dither to reduce or enhance texture.'),
  bloom: unit(0,'Optional highlight glow before palette mapping. Zero disables.')
};
function tool(name, description, properties, required) {
  return {name,description,inputSchema:{type:'object',properties,required,additionalProperties:false}};
}
const tools = [
  tool('inspect_sprite','Inspect dimensions, frame count and layers in Aseprite.',fields,['project','input']),
  tool('pixelize','Convert a single image to an indexed .aseprite and PNG in a fresh WorkFlowTH/Local/Temp folder.',
       {...fields,...options},['project','input','width'])
];
function check(condition, message) { if (!condition) throw new Error(message); }
function inside(root, name) {
  check(typeof name === 'string' && !isAbsolute(name) && !name.includes(':'), 'Expected project-relative path');
  const path = realpathSync.native(resolve(root,name));
  const part = relative(root,path);
  check(part && !isAbsolute(part) && part !== '..' && !part.startsWith('..'+sep), 'Path outside project');
  return path;
}
function invoke(name, args) {
  const selected = tools.find(t => t.name === name);
  check(selected && args && typeof args === 'object', 'Unknown tool or missing arguments');
  const {properties,required} = selected.inputSchema;
  for (const k of required) check(Object.hasOwn(args,k), 'Missing '+k);
  for (const [k,v] of Object.entries(args)) {
    check(Object.hasOwn(properties,k), 'Unknown field: '+k);
    const rule = properties[k];
    if (rule.type === 'string') check(typeof v === 'string' && v.length>0, 'Invalid '+k);
    if ('minimum' in rule) check(Number.isFinite(v) && v>=rule.minimum && v<=rule.maximum &&
      (rule.type!=='integer' || Number.isInteger(v)), 'Invalid '+k);
  }
  check(exe && isAbsolute(exe) && existsSync(exe), 'Set an absolute Aseprite executable path');
  check(isAbsolute(args.project), 'Provide an absolute project root');
  const root = realpathSync.native(args.project);
  check(existsSync(join(root,'WorkFlowTH','Map.md')) || existsSync(join(root,'ProjectSettings','ProjectVersion.txt')),
    'WorkFlowTH workspace or Unity project not found');
  const input = inside(root,args.input);
  check(/\.(png|jpe?g|ase|aseprite)$/i.test(input) && statSync(input).isFile(), 'Unsupported input');
  const params = {input,mode:name};
  if (name==='pixelize') {
    for (const k of ['width','colors','dither','regionDither','bloom']) params[k]=args[k]??options[k].default;
    if (args.regionMask) {
      check(args.regionPolygon===undefined,'Choose a mask or a polygon');
      params.mask=inside(root,args.regionMask);
      check(/\.png$/i.test(params.mask) && statSync(params.mask).isFile(),'Expected a PNG mask');
    } else if (args.regionPolygon!==undefined) {
      const points=args.regionPolygon;
      check(Array.isArray(points) && points.length>=3 && points.length<=128 &&
        points.every(pt=>Array.isArray(pt) && pt.length===2 && pt.every(n=>Number.isFinite(n) && n>=0 && n<=1)),
        'Use 3 to 128 normalized [x,y] points');
      params.polygon=points.map(pt=>pt.join(',')).join('|');
    } else check(args.regionDither===undefined,'regionDither requires regionMask or regionPolygon');
    if (args.ramps!==undefined) {
      const list=args.ramps;
      check(Array.isArray(list) && list.length && list.every(row=>Array.isArray(row) && row.length &&
        row.every(c=>typeof c==='string' && /^#[0-9a-f]{6}$/i.test(c))), 'Invalid color ramps');
      check(list.flat().length<=params.colors, 'Ramps exceed color limit');
      params.ramps=list.map(row=>row.join(',')).join('|');
    }
    const local=inside(root,'WorkFlowTH/Local/Temp');
    check(local===join(root,'WorkFlowTH','Local','Temp'), 'Use an unlinked local output folder');
    params.out=mkdtempSync(join(local,'pixel-'));
  }
  const cli=['-b',...Object.entries(params).flatMap(([k,v])=>['--script-param',k+'='+v]),'--script',script];
  let raw;
  try {
    raw=execFileSync(exe,cli,{encoding:'utf8',windowsHide:true,timeout:90000,stdio:['ignore','pipe','pipe']});
  } catch(e) { throw new Error(String(e.stderr || e.stdout || e.message).slice(-900)); }
  const status=raw.split(/\r?\n/).find(line=>line.startsWith('WTH:'));
  check(status, 'Aseprite did not finish: '+raw.slice(-500));
  const result=JSON.parse(status.slice(4));
  if (params.out) {
    result.png=join(params.out,'pixel.png');
    result.sprite=join(params.out,'pixel.aseprite');
    check([result.png,result.sprite].every(f=>statSync(f).size>0),'Missing output');
  }
  return result;
}

function reply(id, data) { process.stdout.write(JSON.stringify({jsonrpc:'2.0',id,...data})+'\n'); }
for await (const line of createInterface({input:process.stdin,crlfDelay:Infinity})) {
  let req;
  try {req=JSON.parse(line);} catch {reply(null,{error:{code:-32700,message:'Parse error'}});continue;}
  if (req?.id===undefined) continue;
  const {id,method,params}=req;
  if (method==='initialize') {
    const versions=['2025-11-25','2025-06-18','2025-03-26','2024-11-05'];
    reply(id,{result:{protocolVersion:versions.includes(params?.protocolVersion)?params.protocolVersion:versions[0],
      serverInfo:{name:'aseprite',version:'1.0.0'},capabilities:{tools:{}}}});
  } else if (method==='ping') reply(id,{result:{}});
  else if (method==='tools/list') reply(id,{result:{tools}});
  else if (method==='tools/call') {
    try {reply(id,{result:{content:[{type:'text',text:JSON.stringify(invoke(params.name,params.arguments))}]}});}
    catch (e) {reply(id,{result:{isError:true,content:[{type:'text',text:e.message}]}});}
  } else reply(id,{error:{code:-32601,message:'Method not found'}});
}
