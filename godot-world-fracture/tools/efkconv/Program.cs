// efkconv: an Effekseer editor project (.efkproj) to the .efkefc the Godot plug-in imports, through the editor's own
// EffekseerCore (load, then save). Usage: efkconv in.efkproj out.efkefc
using System;
class P {
	static int Main(string[] a) {
		Effekseer.Core.Initialize("en");
		if (!Effekseer.Core.LoadFrom(a[0])) { Console.Error.WriteLine("load failed: " + a[0]); return 1; }
		Effekseer.Core.SaveTo(a[1]);
		Console.WriteLine("ok " + a[1]);
		return 0;
	}
}
