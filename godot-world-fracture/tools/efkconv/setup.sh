#!/usr/bin/env bash
# efkconv: Effekseer editor projects (.efkproj) to the .efkefc the Godot plug-in imports, through the editor's own
# EffekseerCore at the plug-in's release (1.80.7). Builds with the .NET 8 SDK (apt: dotnet-sdk-8.0), no NuGet: the core's
# IronPython script host, its package (.efkpkg) and glTF code are left out, Newtonsoft.Json is swapped for System.Text.Json.
#   tools/efkconv/setup.sh                      clone + trim the core to /tmp/efkcore, build tools/efkconv
#   dotnet tools/efkconv/bin/Release/net8.0/efkconv.dll in.efkproj out.efkefc
# Convert next to the effect's REAL textures: Effekseer stores UVs in pixels and reads each texture's size (the sample
# repo's textures are Git LFS — fetch them from media.githubusercontent.com first, or every sprite draws as a square).
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
CORE=${EFKCORE:-/tmp/efkcore}
if [ ! -d "$CORE" ]; then
	SRC=$(mktemp -d)
	GIT_LFS_SKIP_SMUDGE=1 git clone -q --depth 1 --branch 1807 --filter=blob:none --sparse https://github.com/effekseer/Effekseer "$SRC/e"
	git -C "$SRC/e" sparse-checkout set Dev/Editor/EffekseerCore
	cp -r "$SRC/e/Dev/Editor/EffekseerCore" "$CORE"
	cd "$CORE"
	sed -i 's|<TargetFramework>net9.0</TargetFramework>|<TargetFramework>net8.0</TargetFramework>|' EffekseerCore.csproj
	sed -i -E '/<PackageReference Include="(IronPython|Microsoft.CSharp|Newtonsoft.Json)"/d' EffekseerCore.csproj
	rm -f IO/EfkPkg.cs IO/EfkPkgImporter.cs Exporter/glTFExporter.cs
	grep -rl -E "^using (static )?(IronPython|Microsoft.Scripting)" --include=*.cs . | xargs -r sed -i -E '/^using (static )?(IronPython|Microsoft.Scripting)/d'
	sed -i 's|using Newtonsoft.Json;||; s|using Newtonsoft.Json.Linq;|using System.Text.Json.Nodes;|; s|public JObject EditorData = null;|public JsonNode EditorData = null;|; s|EditorData = JsonConvert.DeserializeObject<JObject>(jsonText);|EditorData = JsonNode.Parse(jsonText.TrimEnd((char)0));|; s|string jsonText = JsonConvert.SerializeObject(EditorData);|string jsonText = EditorData.ToJsonString();|' Utils/MaterialInformation.cs
	cat > Script/Compiler.cs <<'CS'
namespace Effekseer.Script
{
	// efkconv: the editor's IronPython script host left out (a converter runs no scripts)
	class Compiler
	{
		public static void Initialize() { }
		public static void Dispose() { }
		public static bool CompileScript<T>(string path, out T result, out string error) where T : class
		{ result = null; error = "scripts are off in efkconv"; return false; }
	}
}
CS
	cp "$HERE/nuget.config" .
fi
cd "$HERE" && EFKCORE="$CORE" dotnet build -c Release -v q
