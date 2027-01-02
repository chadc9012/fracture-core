# The first Blender cars (owner Jan 1 15:21: "Use blender to create vehicles don't like how they come out on meshy")

Built by `godot-world-fracture/tools/blender/car_builder.py` (run with Python's `bpy`), rendered in Blender Cycles.
These are the renders for the owner to judge before the rest of the fleet gets the same treatment.

| File | Car | In the game |
| --- | --- | --- |
| street_*.jpg | **Vantage S4**: a four-door sports sedan (the quality bar's blue car) | models/fleet/blender/street.glb |
| muscle_*.jpg | **Rift Runner RT**: a two-door muscle coupe, long hood with a bulge, fastback, ducktail, quad pipes | models/fleet/blender/muscle.glb |
| offroad_*.jpg | **Goliath Trail 4x4**: a four-door off-roader, flares, bull bar, rack, snorkel, spare, rock sliders | models/fleet/blender/offroad.glb |

Each model has real parts for the damage (driving/vehicle_damage.gd): the glass panes are their own meshes
(Glass_front, Glass_back, Glass_L0…), the wheels are nodes (Wheel_FL/FR/RL/RR, each a Tyre_* and a Rim_*), the lights
are Light_head / Light_tail. Shooting a window breaks that pane; shooting a tyre flattens that tyre.
`sheet.jpg` shows all nine views.

## Second pass (owner Jan 1 18:54: "Can we give those cars detail and texture to render realistic")

Texture maps painted in code (`tools/blender/car_textures.py` → `tools/blender/textures/`): tyre sidewall lettering (our own
STRATA brand), tread sipes, dirt on the off-road tyres; drilled brake discs; honeycomb grille; LED tail-light bars; plates
with text; shield badges; metallic paint flake; plastic grain; dash screens. New parts: headlights with depth (housing,
chrome reflector, projectors, lit rings, a clear lens), tail lights with depth, wipers, aerials, the off-roader's LED light
bar, mirror indicators, a fuel door, bumper seams, the black border on the windscreen and back glass, and an interior with
leather seats, a three-spoke wheel, a dash and its screens. Lit by real outdoor captures (Poly Haven, CC0:
tools/blender/hdri/). The game models carry the same maps.
