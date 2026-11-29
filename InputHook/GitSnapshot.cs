using System.Diagnostics;
using System.Text;
using Microsoft.CodeAnalysis;
using Microsoft.CodeAnalysis.CSharp;
using Microsoft.CodeAnalysis.Text;

namespace WorkFlowTH.InputHook;

internal sealed class GitSnapshot : IDisposable
{
    private readonly Process _batch = Start("cat-file", "--batch");
    private readonly Dictionary<(string, string), SyntaxTree> _cache = new();

    private static Process Start(params string[] args)
    {
        var info = new ProcessStartInfo("git")
        {
            UseShellExecute = false, RedirectStandardOutput = true, RedirectStandardInput = true,
            StandardOutputEncoding = Encoding.UTF8
        };
        foreach (var arg in args) info.ArgumentList.Add(arg);
        return Process.Start(info) ?? throw new IOException("Git 실행 실패");
    }

    public static string[] Paths(params string[] args)
    {
        using var git = Start(args);
        git.StandardInput.Close();
        var output = git.StandardOutput.ReadToEnd();
        git.WaitForExit();
        if (git.ExitCode != 0) throw new IOException($"git {args[0]} 실패");
        return output.Split('\0', StringSplitOptions.RemoveEmptyEntries);
    }

    public static bool HasHead()
    {
        using var git = Start("rev-parse", "--verify", "--quiet", "HEAD");
        git.WaitForExit();
        return git.ExitCode == 0;
    }

    public Dictionary<string, SyntaxTree> Read(bool index)
    {
        var result = new Dictionary<string, SyntaxTree>(StringComparer.Ordinal);
        if (!index && !HasHead()) return result;
        var entries = index ? Paths("ls-files", "--stage", "-z", "--", "Assets")
                            : Paths("ls-tree", "-rz", "HEAD", "--", "Assets");
        foreach (var entry in entries)
        {
            int tab = entry.IndexOf('\t');
            string path = entry.Substring(tab + 1);
            if (!path.EndsWith(".cs", StringComparison.OrdinalIgnoreCase)
                || path.StartsWith("Assets/Plugins/", StringComparison.OrdinalIgnoreCase)
                || path.StartsWith("Assets/ThirdParty/", StringComparison.OrdinalIgnoreCase)) continue;
            var fields = entry.Substring(0, tab).Split(' ');
            if (!fields[0].StartsWith("100", StringComparison.Ordinal)) continue;
            string oid = fields[index ? 1 : 2];
            if (!_cache.TryGetValue((oid, path), out var tree))
            {
                using var bytes = ReadBlob(oid);
                var source = SourceText.From(bytes);
                // 양쪽 빌드 분기의 입력 호출을 검사한다. 줄 번호는 그대로 보존한다.
                var text = System.Text.RegularExpressions.Regex.Replace(source.ToString(),
                    @"(?m)^[ \t]*#[ \t]*(?:if|elif|else|endif)\b[^\r\n]*", "");
                tree = CSharpSyntaxTree.ParseText(text, path: path);
                _cache.Add((oid, path), tree);
            }
            result[path] = tree;
        }
        return result;
    }

    private MemoryStream ReadBlob(string oid)
    {
        _batch.StandardInput.Write(oid + "\n");
        _batch.StandardInput.Flush();
        var stream = _batch.StandardOutput.BaseStream;
        var header = new StringBuilder();
        int ch;
        while ((ch = stream.ReadByte()) >= 0 && ch != '\n') header.Append((char)ch);
        var fields = header.ToString().Split(' ');
        if (fields.Length != 3 || fields[1] != "blob") throw new IOException($"Git blob 오류: {oid}");
        byte[] bytes = new byte[int.Parse(fields[2])];
        for (int offset = 0; offset < bytes.Length;)
        {
            int read = stream.Read(bytes, offset, bytes.Length - offset);
            if (read == 0) throw new EndOfStreamException();
            offset += read;
        }
        if (stream.ReadByte() != '\n') throw new IOException("Git blob 구분자 오류");
        return new MemoryStream(bytes);
    }

    public void Dispose()
    {
        _batch.StandardInput.Close();
        _batch.WaitForExit();
        _batch.Dispose();
    }
}
