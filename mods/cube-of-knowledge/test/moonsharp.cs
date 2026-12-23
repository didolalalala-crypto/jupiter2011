using System; using System.IO; using MoonSharp.Interpreter; using MoonSharp.Interpreter.Loaders;
class P { static int Main(string[] a) {
  Script.DefaultOptions.ScriptLoader = new FileSystemScriptLoader();
  var s = new Script(CoreModules.Preset_Complete);
  s.Options.DebugPrint = x => Console.WriteLine(x);
  ((ScriptLoaderBase)s.Options.ScriptLoader).ModulePaths = new string[] { "./test/?.lua", "./?.lua" };
  ((ScriptLoaderBase)s.Options.ScriptLoader).IgnoreLuaPathGlobal = true; var pk = new Table(s); pk["path"] = ""; s.Globals["package"] = pk;
  var t = new Table(s); for (int i = 1; i < a.Length; i++) t[i] = a[i]; t[0] = a[0]; s.Globals["arg"] = t;
  try { s.DoFile(a[0]); } catch (InterpreterException e) { Console.WriteLine("ERROR " + e.DecoratedMessage); return 1; }
  return 0; } }
