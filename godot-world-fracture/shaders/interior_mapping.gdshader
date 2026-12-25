shader_type spatial;
// Interior mapping on a flat building quad (owner, Dec 25 17:47, his three prompts as given): a grid of `cols` x `rows`
// windows over the quad's UV, a virtual room box `room_depth` deep projected behind each one by ray-plane intersection
// in tangent space; back walls, side walls, floors and ceilings from the room atlas (textures/interior_atlas.png); a
// glass layer on top with Fresnel reflection and a little roughness. `scifi` turns the rooms into Destiny-style tech bays
// (white geometric panels, cyan holo monitors, server racks, the glow mask, data-stream scanlines) behind gold-tinted
// glass. Every room is hashed from its grid cell: light on or off (~30% dark), brightness, warm / cool, and its curtains
// or blinds. The room function lives in interior_rooms.gdshaderinc (the city's facades use the same one).
render_mode cull_back;
#include "res://shaders/interior_rooms.gdshaderinc"

uniform float cols = 6.0;
uniform float rows = 10.0;
uniform vec2 quad_size = vec2(18.0, 32.0);     // the quad in metres (so rooms are the right shape)
uniform float room_depth = 4.0;                 // metres
uniform float scifi : hint_range(0.0, 1.0) = 0.0;
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;
uniform vec3 glass_tint : source_color = vec3(0.55, 0.65, 0.72);
uniform vec3 gold_tint : source_color = vec3(0.95, 0.78, 0.42);
uniform float reflection : hint_range(0.0, 1.0) = 0.55;
uniform float glass_roughness : hint_range(0.0, 1.0) = 0.08;
uniform vec3 frame_color : source_color = vec3(0.16, 0.17, 0.19);
uniform float frame = 0.06;                     // mullion width, fraction of a cell
uniform float flip_v = 1.0;                     // 1 when the quad's V runs down (Godot's QuadMesh / PlaneMesh)

void fragment() {
	vec2 cell_m = quad_size / vec2(cols, rows);
	vec2 uvg = vec2(UV.x, flip_v > 0.5 ? 1.0 - UV.y : UV.y);
	vec2 g = uvg * vec2(cols, rows);
	// the view ray into the room, in the quad's tangent space (view space → tangent / binormal / inward normal)
	vec3 v_in = -VIEW;
	float bsign = flip_v > 0.5 ? -1.0 : 1.0;
	vec3 d = vec3(dot(v_in, TANGENT) / cell_m.x, bsign * dot(v_in, BINORMAL) / cell_m.y, dot(v_in, -NORMAL) / room_depth);
	float dist = length(VERTEX);
	float lod = clamp(log2(dist / (cell_m.x * 6.0)) + 1.0, 0.0, 6.0);
	vec3 room;
	vec3 glow;
	float cover;
	interior_core(g, d, lod, scifi, night, seed, TIME, 1.0, room, glow, cover);
	// the glass: Fresnel reflection of a sky-ish tint (the real sky comes through ROUGHNESS / METALLIC and the scene's
	// reflection probes / SSR), gold on the megastructures
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 tint = mix(glass_tint, gold_tint, scifi);
	float refl = clamp(mix(0.06, 1.0, fres) * reflection, 0.0, 1.0) * mix(1.0, 0.45, night);
	vec3 c = mix(vec3(0.02), tint * 0.6, refl);
	// mullions and floor slabs
	vec2 f = fract(g);
	float aa = fwidth(g.x) * 1.2;
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y) * cell_m.y / cell_m.x);
	float fr = 1.0 - smoothstep(frame, frame + aa, edge);
	ALBEDO = mix(c, frame_color, fr);
	EMISSION = (room + glow) * (1.0 - fr) * (1.0 - refl * 0.7);
	ROUGHNESS = mix(glass_roughness, 0.6, fr);
	METALLIC = mix(0.15 + 0.5 * scifi, 0.8, fr);
	SPECULAR = 0.6;
}
