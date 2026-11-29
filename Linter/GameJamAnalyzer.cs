using System;
using System.Collections.Immutable;
using System.Text.RegularExpressions;
using Microsoft.CodeAnalysis;
using Microsoft.CodeAnalysis.CSharp;
using Microsoft.CodeAnalysis.CSharp.Syntax;
using Microsoft.CodeAnalysis.Diagnostics;
using Microsoft.CodeAnalysis.Operations;

namespace WorkFlowTH.Lint
{
    [DiagnosticAnalyzer(LanguageNames.CSharp)]
    public sealed class GameJamAnalyzer : DiagnosticAnalyzer
    {
        private static readonly DiagnosticDescriptor _privateFieldRule = Rule(
            "WTH001", "private 필드 표기", "'{0}' 필드를 _moveSpeed처럼 _camelCase로 작성하세요.");
        private static readonly DiagnosticDescriptor _constantRule = Rule(
            "WTH002", "상수 표기", "'{0}' 상수를 MAX_ITEM_COUNT처럼 UPPER_SNAKE_CASE로 작성하세요.");
        private static readonly DiagnosticDescriptor _legacyInputRule = Rule(
            "WTH003", "구 입력 API 사용", "UnityEngine.Input.{0} 대신 프로젝트의 Input System 입력 액션을 사용하세요.");

        // 대소문자가 없는 한글 식별자도 허용한다.
        private static readonly Regex _fieldPattern = new Regex(@"\A_[\p{Ll}\p{Lo}][\p{L}\p{M}\p{Nd}]*\z");
        private static readonly Regex _constantPattern = new Regex(
            @"\A[\p{Lu}\p{Lo}][\p{Lu}\p{Lo}\p{M}\p{Nd}]*(_[\p{Lu}\p{Lo}\p{Nd}][\p{Lu}\p{Lo}\p{M}\p{Nd}]*)*\z");

        public override ImmutableArray<DiagnosticDescriptor> SupportedDiagnostics =>
            ImmutableArray.Create(_privateFieldRule, _constantRule, _legacyInputRule);

        public override void Initialize(AnalysisContext context)
        {
            context.ConfigureGeneratedCodeAnalysis(GeneratedCodeAnalysisFlags.None);
            context.EnableConcurrentExecution();
            context.RegisterSyntaxNodeAction(CheckVariable, SyntaxKind.VariableDeclarator);
            context.RegisterCompilationStartAction(start =>
            {
                var input = start.Compilation.GetTypeByMetadataName("UnityEngine.Input");
                if (input?.ContainingAssembly.Name != "UnityEngine.InputLegacyModule") return;
                start.RegisterOperationAction(op => CheckInput(op, input),
                    OperationKind.Invocation, OperationKind.PropertyReference);
            });
        }

        private static DiagnosticDescriptor Rule(string id, string title, string message) =>
            new DiagnosticDescriptor(id, title, message, "WorkFlowTH", DiagnosticSeverity.Warning, true);

        private static bool IsGameScript(SyntaxTree tree)
        {
            string path = tree.FilePath.Replace('\\', '/');
            if (System.IO.Path.IsPathRooted(path))
            {
                if (path.IndexOf("/Library/PackageCache/", StringComparison.OrdinalIgnoreCase) >= 0) return false;
                int index = path.IndexOf("/Assets/", StringComparison.OrdinalIgnoreCase);
                if (index < 0) return false;
                path = path.Substring(index + 1);
            }
            return path.StartsWith("Assets/", StringComparison.OrdinalIgnoreCase)
                && !path.StartsWith("Assets/Plugins/", StringComparison.OrdinalIgnoreCase)
                && !path.StartsWith("Assets/ThirdParty/", StringComparison.OrdinalIgnoreCase);
        }

        private static void CheckVariable(SyntaxNodeAnalysisContext context)
        {
            var variable = (VariableDeclaratorSyntax)context.Node;
            if (!IsGameScript(variable.SyntaxTree)) return;
            var name = variable.Identifier.ValueText;
            var declaration = variable.Parent?.Parent;
            DiagnosticDescriptor rule;
            if (declaration is LocalDeclarationStatementSyntax local && local.Modifiers.Any(SyntaxKind.ConstKeyword)
                || declaration is FieldDeclarationSyntax field && field.Modifiers.Any(SyntaxKind.ConstKeyword))
            {
                if (_constantPattern.IsMatch(name)) return;
                rule = _constantRule;
            }
            else
            {
                if (!(declaration is FieldDeclarationSyntax) || _fieldPattern.IsMatch(name)) return;
                var symbol = context.SemanticModel.GetDeclaredSymbol(variable, context.CancellationToken);
                if (symbol?.DeclaredAccessibility != Accessibility.Private) return;
                rule = _privateFieldRule;
            }
            context.ReportDiagnostic(Diagnostic.Create(rule, variable.Identifier.GetLocation(), name));
        }

        private static void CheckInput(OperationAnalysisContext context, INamedTypeSymbol input)
        {
            var op = context.Operation;
            if (!IsGameScript(op.Syntax.SyntaxTree)) return;
            ISymbol member = op is IInvocationOperation call
                ? (ISymbol)call.TargetMethod : ((IPropertyReferenceOperation)op).Property;
            if (SymbolEqualityComparer.Default.Equals(member.ContainingType, input))
                context.ReportDiagnostic(Diagnostic.Create(_legacyInputRule, op.Syntax.GetLocation(), member.Name));
        }
    }
}
