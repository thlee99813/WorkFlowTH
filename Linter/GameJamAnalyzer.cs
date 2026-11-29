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
        private static readonly DiagnosticDescriptor _frameSearchRule = Rule(
            "WTH004", "프레임마다 씬 검색", "{0}에서 {1}을 직접 호출합니다. Inspector에 연결하거나 초기화할 때 참조를 저장하세요.");

        // 대소문자가 없는 한글 식별자도 허용한다.
        private static readonly Regex _fieldPattern = new Regex(@"\A_[\p{Ll}\p{Lo}][\p{L}\p{M}\p{Nd}]*\z");
        private static readonly Regex _constantPattern = new Regex(
            @"\A[\p{Lu}\p{Lo}][\p{Lu}\p{Lo}\p{M}\p{Nd}]*(_[\p{Lu}\p{Lo}\p{Nd}][\p{Lu}\p{Lo}\p{M}\p{Nd}]*)*\z");

        public override ImmutableArray<DiagnosticDescriptor> SupportedDiagnostics =>
            ImmutableArray.Create(_privateFieldRule, _constantRule, _legacyInputRule, _frameSearchRule);

        public override void Initialize(AnalysisContext context)
        {
            context.ConfigureGeneratedCodeAnalysis(GeneratedCodeAnalysisFlags.None);
            context.EnableConcurrentExecution();
            context.RegisterSyntaxNodeAction(CheckVariable, SyntaxKind.VariableDeclarator);
            context.RegisterOperationAction(CheckFrameSearch, OperationKind.Invocation);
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

        private static void CheckFrameSearch(OperationAnalysisContext context)
        {
            var call = (IInvocationOperation)context.Operation;
            var target = call.TargetMethod;
            bool isSearch = target.ContainingType.Name switch
            {
                "GameObject" => target.Name is "Find" or "FindWithTag" or "FindGameObjectWithTag" or "FindGameObjectsWithTag",
                "Object" => target.Name is "FindAnyObjectByType" or "FindFirstObjectByType" or "FindObjectsByType"
                    or "FindObjectOfType" or "FindObjectsOfType",
                _ => false
            };
            if (!isSearch || target.ContainingAssembly.Name != "UnityEngine.CoreModule"
                || target.ContainingNamespace.ToDisplayString() != "UnityEngine"
                || !IsGameScript(call.Syntax.SyntaxTree)) return;

            if (!(context.ContainingSymbol is IMethodSymbol method) || method.IsStatic || !method.ReturnsVoid
                || method.Parameters.Length != 0 || method.Arity != 0
                || !(method.Name is "Update" or "LateUpdate" or "FixedUpdate")) return;

            // 콜백으로 넘긴 람다와 지역 함수는 다른 시점에 실행될 수 있다.
            foreach (var ancestor in call.Syntax.Ancestors())
            {
                if (ancestor is AnonymousFunctionExpressionSyntax or LocalFunctionStatementSyntax) return;
                if (ancestor is MethodDeclarationSyntax) break;
            }

            for (var type = method.ContainingType.BaseType; type != null; type = type.BaseType)
            {
                if (type.Name != "MonoBehaviour" || type.ContainingAssembly.Name != "UnityEngine.CoreModule"
                    || type.ContainingNamespace.ToDisplayString() != "UnityEngine") continue;
                context.ReportDiagnostic(Diagnostic.Create(_frameSearchRule, call.Syntax.GetLocation(), method.Name, target.Name));
                return;
            }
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
