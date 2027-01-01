# The far crowd's people (owner, Jan 1: LODs + vertex animation textures): each of the street's Meshy people decimated
# to TARGET triangles with its armature, weights and walk kept, for tools/bake_vat.gd to bake. 160 of them at full
# detail would be ~5.5 million vertices a frame; at ~3k triangles each it is under half a million.
#   python3 tools/make_crowd_lod.py                (pip's bpy; Blender itself works too: blender -b -P …)
# Writes models/vat/src/<id>.glb with no images (the bake takes each surface's material from the full model).
import bpy, os, sys
TARGET = 3000
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, ".."))
IDS = ["civ-tee", "people-beige-suit", "people-hoodie-backpack", "people-grey-suit", "civ-business", "people-crop-jeans", "people-sundress", "people-leather-jacket"]
os.makedirs(os.path.join(ROOT, "models/vat/src"), exist_ok=True)
for pid in IDS:
    src = os.path.join(ROOT, "models/characters/%s.glb" % pid)
    if not os.path.exists(src):
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    tot = sum(len(o.data.polygons) for o in meshes)
    ratio = min(1.0, TARGET / max(tot, 1))
    for o in meshes:
        m = o.modifiers.new("dec", "DECIMATE")
        m.ratio = ratio
        m.use_collapse_triangulate = True
        # apply the decimate but keep the armature modifier live (so the export keeps the skin)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier="dec")
    dst = os.path.join(ROOT, "models/vat/src/%s.glb" % pid)
    bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_image_format="NONE", export_animations=True, export_skins=True, export_yup=True)
    print("crowd lod", pid, tot, "->", sum(len(o.data.polygons) for o in meshes), "tris")
