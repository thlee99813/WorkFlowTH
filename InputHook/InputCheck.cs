using Microsoft.CodeAnalysis;
using Microsoft.CodeAnalysis.CSharp;
using Microsoft.CodeAnalysis.CSharp.Syntax;

namespace WorkFlowTH.InputHook;

internal static class InputCheck
{
    private sealed record Use(string Key, int Line, string Member);

    public static int Run(string data)
    {
        using var git = new GitSnapshot();
        var staged = git.Read(index: true);
        var head = git.Read(index: false);
        var refs = new List<MetadataReference>
        {
            MetadataReference.CreateFromFile(Path.Combine(data, "NetStandard/ref/2.1.0/netstandard.dll"))
        };
        string modules = Path.Combine(data, "Managed/UnityEngine");
        foreach (string file in Directory.GetFiles(modules, "*.dll"))
            refs.Add(MetadataReference.CreateFromFile(file));
        var before = CSharpCompilation.Create("Before", head.Values, refs);
        var after = CSharpCompilation.Create("After", staged.Values, refs);
        var input = after.GetTypeByMetadataName("UnityEngine.Input")
            ?? throw new InvalidDataException("UnityEngine.InputLegacyModule을 찾을 수 없어.");
        var names = input.GetMembers().Select(member => member.Name).ToHashSet();
        var renames = new Dictionary<string, string>();
        var pairs = GitSnapshot.Paths("diff", "--cached", "--relative", "--name-status", "-z",
            "--find-renames", "--diff-filter=R", "--", "Assets");
        for (int i = 0; i < pairs.Length; i += 3) renames[pairs[i + 2]] = pairs[i + 1];

        bool blocked = false;
        foreach (var (path, tree) in staged)
        {
            head.TryGetValue(renames.GetValueOrDefault(path, path), out var old);
            var current = FindUses(after, tree, names).ToList();
            if (current.Count == 0) continue;
            var remaining = old == null ? new Dictionary<string, int>()
                : FindUses(before, old, names).GroupBy(hit => hit.Key).ToDictionary(g => g.Key, g => g.Count());
            foreach (var hit in current)
            {
                if (remaining.GetValueOrDefault(hit.Key) > 0) { remaining[hit.Key]--; continue; }
                Console.Error.WriteLine($"{path}:{hit.Line}: WTH003 UnityEngine.Input.{hit.Member} 대신 New Input System을 사용해.");
                blocked = true;
            }
        }
        return blocked ? 1 : 0;
    }

    private static IEnumerable<Use> FindUses(CSharpCompilation compilation, SyntaxTree tree, HashSet<string> names)
    {
        SemanticModel? model = null;
        foreach (var name in tree.GetRoot().DescendantNodes().OfType<IdentifierNameSyntax>())
        {
            if (!names.Contains(name.Identifier.ValueText)) continue;
            model ??= compilation.GetSemanticModel(tree);
            var info = model.GetSymbolInfo(name);
            var symbol = info.Symbol ?? info.CandidateSymbols.FirstOrDefault();
            if (symbol?.ContainingType?.ToDisplayString() != "UnityEngine.Input"
                || symbol.ContainingAssembly.Name != "UnityEngine.InputLegacyModule") continue;
            SyntaxNode expr = name.Parent is MemberAccessExpressionSyntax member && member.Name == name ? member : name;
            if (expr.Parent is InvocationExpressionSyntax call && call.Expression == expr) expr = call;
            string key = string.Join(" ", expr.DescendantTokens().Select(t => t.Text));
            yield return new Use(key, name.GetLocation().GetLineSpan().StartLinePosition.Line + 1, symbol.Name);
        }
    }
}
