#!/bin/bash
# World Fracture: build the Unreal editor for this Mac (with the Steam/PC code) and render Lumen stills of the Nexus street.
# Logs to ~/WorldFracture/logs/unreal-render.log; stills go to ~/WorldFracture/shots/unreal.
# Needs unreal.tgz (the repo's unreal/) next to it; reuses proj/ from the Android build (imported models stay).
cd "$(dirname "$0")"; mkdir -p logs shots/unreal; exec > logs/unreal-render.log 2>&1; set -x
UE="/Users/Shared/Epic Games/UE_5.8"
export DEVELOPER_DIR=/Users/sir/Applications/Xcode-26.app/Contents/Developer
mkdir -p proj && rm -rf proj/unreal/Source proj/unreal/Plugins/WorldFractureCore/Source proj/unreal/tools proj/unreal/steam && tar xzf unreal.tgz -C proj
P="$PWD/proj/unreal/WorldFracture.uproject"
"$UE/Engine/Build/BatchFiles/Mac/Build.sh" WorldFractureEditor Mac Development -project="$P" || { echo BUILD_EDITOR_FAILED; exit 1; }
echo BUILD_EDITOR_OK
ED="$UE/Engine/Binaries/Mac/UnrealEditor.app/Contents/MacOS/UnrealEditor"
rm -rf proj/unreal/Saved/Screenshots
"$ED" "$P" -ExecutePythonScript="$PWD/proj/unreal/tools/render_shots.py" -nosplash -log -abslog="$PWD/logs/ue-editor.log" -unattended -NoLiveCoding || echo "EDITOR_EXIT $?"
find proj/unreal/Saved/Screenshots -name 'WF_*.png' -exec cp {} shots/unreal/ \;
ls -la shots/unreal
grep -h "\[WF street\]" proj/unreal/Saved/Logs/WorldFracture.log | tail -40
echo ALL_DONE
