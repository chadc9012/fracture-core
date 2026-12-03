"""Ready a textured Meshy rig for the game (Blender, background).

When Meshy's remesh keeps the texture, its rigged download already carries the character's PBR maps (at 4K) and the
Running / Walking / Combat_Stance clips. This renames the clips to the game's (walk / run / combat, with an "idle" seeded
from combat when Meshy left it out — stand_idle.gd rebuilds idle from the rest pose anyway), scales the maps down to
SIZE and writes one GLB. For an untextured rig use meshy_bake_rig.py instead.

  blender -b -P tools/meshy_prep_rig.py -- RIG.glb OUT.glb [SIZE]
  (or PREP_ARGS="RIG.glb OUT.glb SIZE" when the blender wrapper drops the arguments)
"""
import bpy, sys, os

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else os.environ["PREP_ARGS"].split()
RIG, OUT = argv[0], argv[1]
SIZE = int(argv[2]) if len(argv) > 2 else 2048

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=RIG)

for img in bpy.data.images:
    if img.size[0] > SIZE:
        img.scale(SIZE, SIZE * img.size[1] // max(1, img.size[0]))

NAMES = {"walking": "walk", "running": "run", "combat_stance": "combat", "idle": "idle",
         # the 3v3 players' basketball clips (Meshy Text to Motion, Motion Swift; presets for the cheer and the block hop)
         "dribble_idle": "dribble", "jumpshot": "shoot", "cheer_with_both_hands_up": "cheer", "hop_with_arms_raised": "block",
         "dribble_run": "dribble_run", "dunk": "dunk"}
## clips made in place: Meshy's Motion Swift carries a running clip (and the dunk) across the floor whatever the prompt
## says, so the hips' straight-line travel over the clip is taken out — the bounce and the sway stay, the game moves the
## body itself. A channel is only touched when it ends well away from where it started (a jump comes back down).
IN_PLACE = {"dribble_run", "dunk"}


def _fcurves(action):
    if hasattr(action, "fcurves") and len(action.fcurves):
        return list(action.fcurves)
    out = []
    for layer in getattr(action, "layers", []):
        for strip in layer.strips:
            for bag in getattr(strip, "channelbags", []):
                out.extend(bag.fcurves)
    return out


def make_in_place(action):
    for fc in _fcurves(action):
        if "Hips" not in fc.data_path or not fc.data_path.endswith("location"):
            continue
        keys = fc.keyframe_points
        if len(keys) < 2:
            continue
        f0, f1 = keys[0].co[0], keys[-1].co[0]
        v0, v1 = keys[0].co[1], keys[-1].co[1]
        drift = v1 - v0
        if abs(drift) < 0.05 * max(1.0, abs(v0)) and abs(drift) < 5.0:
            continue
        for k in keys:
            t = (k.co[0] - f0) / max(1e-6, f1 - f0)
            off = drift * t
            k.co[1] -= off
            k.handle_left[1] -= off
            k.handle_right[1] -= off
        fc.update()
for a in list(bpy.data.actions):
    k = a.name.lower().split("|")[-1]
    if k in NAMES:
        a.name = NAMES[k]
        a.use_fake_user = True
for a in bpy.data.actions:
    if a.name in IN_PLACE:
        make_in_place(a)
if not bpy.data.actions.get("idle"):
    seed = bpy.data.actions.get("combat") or bpy.data.actions.get("walk")
    if seed:
        c = seed.copy()
        c.name = "idle"
        c.use_fake_user = True

bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animations=True, export_animation_mode="ACTIONS",
                          export_image_format="JPEG", export_jpeg_quality=92, export_skins=True, export_yup=True)
print("wrote", OUT, "actions", sorted(a.name for a in bpy.data.actions))
