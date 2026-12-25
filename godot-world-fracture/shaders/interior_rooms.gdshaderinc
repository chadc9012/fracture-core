// Interior mapping (owner, Dec 25 17:47 — the GTA 5 window rooms, the Destiny tech bays and the per-room variation):
// a virtual 3D room box behind every window cell, found by intersecting the view ray with the room's five inner planes
// (two side walls, floor, ceiling, back wall) in the cell's own tangent space — so a flat facade shows rooms with depth
// and parallax for free, no geometry. Surfaces come from textures/interior_atlas.png (4 room types × back / side / floor
// / ceiling / overlay, tools/make_interior_atlas.py), what glows from interior_atlas_mask.png.
//
// Per room, hashed from the cell (no two neighbours alike): which room it is, whether its light is on (about 30% dark),
// how bright, warm or cool, and a foreground overlay — curtains, venetian blinds or a roller blind pulled part way down.
// scifi = 1: every room is the tech bay (white panels, cyan holo screens, server racks, data-stream scanlines).
//
// Use: #include "res://shaders/interior_rooms.gdshaderinc", then interior_core(...) (grid space) or interior_world(...)
// (an upright world-space facade, cells of `cell_m` metres).

uniform sampler2D room_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D room_mask : hint_default_black, filter_linear_mipmap, repeat_disable;

float ir_hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }

vec2 ir_atlas_uv(vec2 uv, float col, float row) {
	uv = clamp(uv, vec2(0.004), vec2(0.996));
	return (vec2(col, row) + vec2(uv.x, 1.0 - uv.y)) / vec2(4.0, 5.0);
}

// g: position in cells (integer part = which room, fraction = where on its window); d: the view ray going INTO the
// building in cell units (x across, y up, z = fraction of the room's depth per unit); lod: the atlas mip (the planes
// switch inside a pixel, so mips come from distance, not derivatives); overlay: how strongly curtains / blinds show.
// Outputs `col`, the light coming out of the room as seen through the glass (it goes into EMISSION: a room is lit from
// inside, not by the sun on the facade), `emit` its lamps / screens on top, and `cover` the overlay's coverage.
void interior_core(vec2 g, vec3 d, float lod, float scifi, float night, float seed, float t, float overlay,
		out vec3 col, out vec3 emit, out float cover) {
	vec2 cell = floor(g);
	vec2 f = fract(g);
	col = vec3(0.0);
	emit = vec3(0.0);
	cover = 0.0;
	if (d.z <= 1e-4) {
		return;
	}
	vec3 p = vec3(f, 0.0);
	float tx = d.x > 0.0 ? (1.0 - p.x) / d.x : (d.x < 0.0 ? -p.x / d.x : 1e6);
	float ty = d.y > 0.0 ? (1.0 - p.y) / d.y : (d.y < 0.0 ? -p.y / d.y : 1e6);
	float tz = 1.0 / d.z;
	float tm = min(tz, min(tx, ty));
	vec3 hit = p + d * tm;
	// the room: kind, light on/off, brightness, colour temperature
	float h0 = ir_hash(cell + seed * 13.1);
	float h1 = ir_hash(cell + seed * 7.7 + 19.3);
	float h2 = ir_hash(cell + seed * 3.3 + 41.9);
	float h3 = ir_hash(cell + seed * 5.9 + 63.1);
	float kind = scifi > 0.5 ? 3.0 : floor(h0 * 2.999);
	float on = step(0.3, h1);
	float bright = mix(0.6, 1.35, h2);
	vec3 lamp = scifi > 0.5 ? vec3(0.8, 0.95, 1.0) : mix(vec3(1.0, 0.74, 0.48), vec3(0.86, 0.93, 1.0), step(0.55, h3) * (kind == 1.0 ? 1.0 : 0.6));
	float row;
	vec2 uv;
	float shade;
	if (tm == tz) {
		row = 0.0; uv = hit.xy; shade = 0.85;
	} else if (tm == tx) {
		row = 1.0; uv = vec2(d.x > 0.0 ? hit.z : 1.0 - hit.z, hit.y); shade = 0.7;
	} else if (d.y < 0.0) {
		row = 2.0; uv = vec2(hit.x, hit.z); shade = 0.75;
	} else {
		row = 3.0; uv = vec2(hit.x, 1.0 - hit.z); shade = 1.0;
	}
	vec2 a = ir_atlas_uv(uv, kind, row);
	vec3 surf = textureLod(room_atlas, a, lod).rgb;
	float glow = textureLod(room_mask, a, lod).r;
	// light falls off toward the back of the room and its corners
	float deep = mix(1.0, 0.55, hit.z) * mix(0.8, 1.0, smoothstep(0.0, 0.25, min(min(hit.x, 1.0 - hit.x), hit.y)));
	float day = 1.0 - night;
	// by day the room is daylight from the window, darker than the street; by night its own lamp or nearly nothing
	vec3 lit_day = surf * shade * deep * 0.32;
	vec3 lit_night = surf * shade * deep * lamp * bright * (on * 0.75 + 0.015);
	col = mix(lit_day, lit_night, night);
	emit = surf * glow * lamp * bright * on * mix(0.35, 1.6, night);
	if (scifi > 0.5) {
		// the tech bay's data streams: faint scanlines running up the walls, always on
		float scan = smoothstep(0.93, 1.0, fract(hit.y * 22.0 - t * 0.35 + h0 * 7.0)) * step(row, 1.5);
		emit += vec3(0.2, 0.85, 1.0) * scan * 0.35 * (0.4 + night);
	}
	// the foreground overlay on the window plane: curtains, venetian blinds, a roller blind part way down, the tech
	// bay's frosted band — the kind by hash, the roller's drop by hash
	float okind = scifi > 0.5 ? 3.0 : floor(h3 * 3.999);
	if (okind < 3.0 || scifi > 0.5) {
		vec2 ouv = f;
		if (okind == 2.0) {
			ouv.y = clamp(f.y + mix(0.25, 0.85, h2), 0.0, 1.0);     // the roller's bottom edge slides with the hash
			if (f.y + mix(0.25, 0.85, h2) < 1.0) { ouv.y = -1.0; }
		}
		if (ouv.y >= 0.0) {
			vec2 oa = ir_atlas_uv(ouv, okind, 4.0);
			cover = textureLod(room_mask, oa, lod).r * (okind == 1.0 ? step(0.5, h0) : 1.0) * overlay;
			vec3 cloth = textureLod(room_atlas, oa, lod).rgb;
			vec3 front = cloth * mix(0.3, 0.01, night) + cloth * lamp * on * bright * 0.5 * night;
			col = mix(col, front, cover);
			emit = mix(emit, cloth * lamp * on * 0.25 * night, cover);
		}
	}
}

// an upright facade in world space: `n` its outward normal, `cam` the camera's world position, cells `cell_m` metres
// (width, storey), rooms `depth_m` deep
void interior_world(vec3 wpos, vec3 n, vec3 cam, vec2 cell_m, float depth_m, float scifi, float night, float seed, float t,
		float lod_bias, float overlay, out vec3 col, out vec3 emit, out float cover) {
	vec3 nn = normalize(vec3(n.x, 0.0, n.z) + vec3(1e-5, 0.0, 0.0));
	vec3 tg = vec3(nn.z, 0.0, -nn.x);
	vec2 g = vec2(dot(wpos, tg) / cell_m.x, wpos.y / cell_m.y);
	float dist = max(length(cam - wpos), 1e-3);
	vec3 dir = (wpos - cam) / dist;
	vec3 d = vec3(dot(dir, tg) / cell_m.x, dir.y / cell_m.y, dot(dir, -nn) / depth_m);
	// one atlas texel per screen pixel at ~1 room per 120 px: the mip from the distance in rooms
	float lod = clamp(log2(dist / (cell_m.x * 6.0)) + 1.0 + lod_bias, 0.0, 7.0);
	interior_core(g, d, lod, scifi, night, seed, t, overlay, col, emit, cover);
}
