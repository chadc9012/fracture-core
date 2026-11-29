"""Give a Meshy rig another Meshy soldier's clips (Blender, background).

Meshy's agent rig sometimes comes back with only its rest pose (one 1-frame "clip0") while the walk / run files stay on
the Meshy canvas. Both rigs are Meshy's humanoid template (the same 24 bones, a few names apart: mixamorig: prefixes, and
the spine counted the other way), so the clips are retargeted by world rotation: each bone turns, from its own rest, as
the source bone turns from its rest; the hips also carry the source's travel, scaled by the hip heights.

  SRC_ARGS="RIG.glb CLIPS.glb OUT.glb [SIZE]" blender -b -P tools/meshy_borrow_clips.py
  (RIG: the textured target rig; CLIPS: a game rig whose idle / walk / run to borrow, e.g. models/characters/nexus-infantry.glb)
"""
import bpy, os, sys

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else os.environ["SRC_ARGS"].split()
RIG, CLIPS, OUT = argv[0], argv[1], argv[2]
SIZE = int(argv[3]) if len(argv) > 3 else 2048

bpy.ops.wm.read_factory_settings(use_empty=True)


def load(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    return new, next(o for o in new if o.type == "ARMATURE")


tgt_objs, tgt = load(RIG)
tgt_actions = set(bpy.data.actions)
src_objs, src = load(CLIPS)
clips = [a for a in bpy.data.actions if a not in tgt_actions]

SPINE = {"Spine02": "Spine", "Spine01": "Spine1", "Spine": "Spine2", "neck": "Neck", "head_end": "HeadTop_End"}


def src_name(t):
    n = SPINE.get(t, t)
    for c in ("mixamorig:" + n, n):
        if c in src.data.bones:
            return c
    return None


order = []
def walk(b):
    order.append(b)
    for c in b.children:
        walk(c)
for b in tgt.data.bones:
    if b.parent is None:
        walk(b)

pairs = [(b.name, src_name(b.name)) for b in order]
missing = [t for t, s in pairs if s is None]
print("unmapped", missing)
hips_s = src.data.bones[src_name("Hips")].head_local.z
hips_t = tgt.data.bones["Hips"].head_local.z
k = hips_t / hips_s

for pb in tgt.pose.bones:
    pb.rotation_mode = "QUATERNION"
tgt.animation_data_create()
src.animation_data_create()
scene = bpy.context.scene

for a in clips:
    name = a.name
    src.animation_data.action = a
    if a.slots:
        src.animation_data.action_slot = a.slots[0]
    out = bpy.data.actions.new(name + "_rt")
    tgt.animation_data.action = out
    f0, f1 = int(a.frame_range[0]), int(a.frame_range[1])
    for f in range(f0, f1 + 1):
        scene.frame_set(f)
        posed = {}
        for b in order:
            sname = src_name(b.name)
            rest_t = b.matrix_local
            if sname:
                sb = src.data.bones[sname]
                ms = src.pose.bones[sname].matrix
                rot = ms.to_quaternion() @ sb.matrix_local.to_quaternion().inverted() @ rest_t.to_quaternion()
            else:
                rot = None
            if b.parent:
                pr = b.parent.matrix_local
                chain = posed[b.parent.name] @ pr.inverted() @ rest_t
                loc = chain.to_translation()
                if rot is None:
                    rot = chain.to_quaternion()
            else:
                loc = rest_t.to_translation()
                if sname:
                    loc = loc + (ms.to_translation() - sb.matrix_local.to_translation()) * k
                if rot is None:
                    rot = rest_t.to_quaternion()
            m = rot.to_matrix().to_4x4()
            m.translation = loc
            posed[b.name] = m
            base = (posed[b.parent.name] @ b.parent.matrix_local.inverted() @ rest_t) if b.parent else rest_t
            basis = base.inverted() @ m
            pb = tgt.pose.bones[b.name]
            pb.location = basis.to_translation()
            pb.rotation_quaternion = basis.to_quaternion()
            pb.keyframe_insert("rotation_quaternion", frame=f)
            if not b.parent:
                pb.keyframe_insert("location", frame=f)
    out.use_fake_user = True
    print("retargeted", name, f0, f1)

# only the borrowed clips go out under their game names; the source rig and the rest pose clip go
for a in list(bpy.data.actions):
    if not a.name.endswith("_rt"):
        bpy.data.actions.remove(a)
for a in bpy.data.actions:
    a.name = a.name[:-3]
for o in src_objs:
    bpy.data.objects.remove(o, do_unlink=True)
tgt.animation_data.action = None
for pb in tgt.pose.bones:
    pb.location = (0, 0, 0)
    pb.rotation_quaternion = (1, 0, 0, 0)

for img in bpy.data.images:
    if img.size[0] > SIZE:
        img.scale(SIZE, SIZE * img.size[1] // max(1, img.size[0]))

bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animations=True, export_animation_mode="ACTIONS",
                          export_image_format="JPEG", export_jpeg_quality=92, export_skins=True, export_yup=True)
print("wrote", OUT, "actions", sorted(a.name for a in bpy.data.actions))
