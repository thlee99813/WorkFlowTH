using System.Reflection;
using System.Runtime.Loader;

namespace WorkFlowTH.InputHook;

internal static class Program
{
    private static int Main(string[] args)
    {
        try
        {
            string data = args.Single();
            AssemblyLoadContext.Default.Resolving += (_, name) =>
            {
                var file = Path.Combine(data, "DotNetSdkRoslyn", name.Name + ".dll");
                return File.Exists(file) ? Assembly.LoadFrom(file) : null;
            };
            return InputCheck.Run(data);
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine($"WorkFlowTH 입력 검사 실패: {ex.GetBaseException().Message}");
            return 1;
        }
    }
}
