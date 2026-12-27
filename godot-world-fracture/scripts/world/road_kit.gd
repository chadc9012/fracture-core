extends RefCounted
## The road kit (owner, Dec 6: "i want my streets roads highways to look as clean as the big name game need for speed gta
## forza midnight club all them big name games and more"; picked the shared kit). One road surface every road in the game
## can wear, and the dressing that sells a road at speed:
##   * `material(style)`: a ShaderMaterial for a road strip whose UV is (metres across from the centre line, metres along).
##     Real asphalt (Poly Haven asphalt_02: grain, normal, AO/roughness) at true scale, broken up so it never tiles: big
##     tonal swells, darker resurfaced patches with crisp edges, sealed crack lines, the lanes' wheel tracks polished dark
##     and smooth with an oil drip between them (a circuit gets one rubbered racing line instead), grime at the gutters.
##     The paint is drawn in the shader, so it is crisp at any distance (anti-aliased with fwidth) and worn where tyres
##     run over it: white edge lines, lane dashes (3 m on, 9 m off), a centre line that is a dashed yellow, a double solid
##     yellow or none. `wet` (0..1) darkens it, drops the roughness and opens puddles that mirror the lights.
##   * `studs(...)`: the reflective road studs (cat's eyes) on the lane lines, lit at night.
##   * `gantry(...)`: an overhead highway sign gantry, green signs with the destinations and distances.
##   * `crosswalk(...)`, `stop_line(...)`: zebra stripes and a stop bar as flat painted quads (for the city streets).
## Styles (STYLES): "city" (two lanes each way, double yellow), "highway" (lanes one way, solid edges, studs), "coast" and
## "mountain" (one lane each way, dashed / double yellow), "circuit" (edge lines and a racing line, no lanes), "rural".
##
## Using it on a road built elsewhere (the city avenue, street_slice.gd; the regions' roads, road_grammar.gd):
##   var m := RoadKit.material("city", { "half_width": ROAD_W * 0.5, "wet": 0.6 })
##   # the road mesh's UV must be (x across from the centre line in metres, y along in metres); a plain box road can
##   # use RoadKit.material_world(...) instead, which reads world x / z (a road that runs along z).
## Pure, no nodes (the helpers return nodes for the caller to add).

const DIR := "res://textures/pbr/"

## per style: lanes per direction, centre ("dash", "double", "none", "solid_white"), dash and gap lengths, edge lines,
## line width, the wear (0 fresh .. 1 tired), the base tone
const STYLES := {
	"city": { "lanes": 2, "centre": "double", "dash": 3.0, "gap": 9.0, "edge": true, "line_w": 0.15, "wear": 0.65, "tone": 0.21, "racing": false },
	"highway": { "lanes": 4, "centre": "lanes", "dash": 3.0, "gap": 9.0, "edge": true, "line_w": 0.2, "wear": 0.35, "tone": 0.23, "racing": false },
	"coast": { "lanes": 1, "centre": "dash", "dash": 3.0, "gap": 9.0, "edge": true, "line_w": 0.15, "wear": 0.4, "tone": 0.22, "racing": false },
	"mountain": { "lanes": 1, "centre": "double", "dash": 3.0, "gap": 9.0, "edge": true, "line_w": 0.12, "wear": 0.55, "tone": 0.2, "racing": false },
	"circuit": { "lanes": 1, "centre": "none", "dash": 3.0, "gap": 9.0, "edge": true, "line_w": 0.25, "wear": 0.2, "tone": 0.17, "racing": true },
	"rural": { "lanes": 1, "centre": "dash", "dash": 3.0, "gap": 12.0, "edge": false, "line_w": 0.12, "wear": 0.8, "tone": 0.23, "racing": false },
	# a dirt road (the owner's trail reference, Dec 6): packed earth and loose gravel, two wandering tyre ruts per lane,
	# darker and damp in the ruts, stones thrown to the verges; no paint
	"dirt": { "lanes": 1, "centre": "none", "dash": 3.0, "gap": 9.0, "edge": false, "line_w": 0.1, "wear": 1.0, "tone": 0.36, "racing": false, "dirt": true },
}
## what a surface does to a car and to the ears (the owner's road guide, Dec 6: grip, top speed, mud, the surface tag the
## sound and the tyres read)
const SURFACE := {
	"asphalt": { "grip": 1.0, "speed": 1.0, "mud": 0.0 },
	"dirt": { "grip": 0.72, "speed": 0.88, "mud": 0.45 },
	"mud": { "grip": 0.52, "speed": 0.72, "mud": 1.0 },
}

## the surface tag of a style ("asphalt" or "dirt") and what it does: {tag, grip, speed, mud}
static func surface_of(style: String) -> Dictionary:
	var tag := "dirt" if bool(STYLES.get(style, {}).get("dirt", false)) else "asphalt"
	var out: Dictionary = SURFACE[tag].duplicate()
	out["tag"] = tag
	return out
const CENTRE := { "none": 0, "dash": 1, "double": 2, "lanes": 3, "solid_white": 4 }

static var _shader: Shader
static var _cache := {}

## the road surface for a strip `half_width` metres either side of its centre line (opts: half_width, wet, tint, lanes,
## centre, seed). The strip may run wider than the road (its shoulders): past the edge line it reads as worn shoulder.
static func material(style := "city", opts := {}) -> ShaderMaterial:
	var st: Dictionary = STYLES.get(style, STYLES.city).duplicate()
	st.merge(opts, true)
	var key := style + str(opts)
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = shader()
	m.set_shader_parameter("half_w", float(st.get("half_width", 7.0)))
	m.set_shader_parameter("lanes", float(st.lanes))
	m.set_shader_parameter("centre_mode", float(CENTRE.get(String(st.centre), 1)))
	m.set_shader_parameter("dash_len", float(st.dash))
	m.set_shader_parameter("gap_len", float(st.gap))
	m.set_shader_parameter("edge_lines", 1.0 if bool(st.edge) else 0.0)
	m.set_shader_parameter("line_w", float(st.line_w))
	m.set_shader_parameter("wear", float(st.wear))
	m.set_shader_parameter("tone", float(st.tone))
	m.set_shader_parameter("racing", 1.0 if bool(st.racing) else 0.0)
	m.set_shader_parameter("wet", float(st.get("wet", 0.0)))
	m.set_shader_parameter("wet_lane", float(st.get("wet_lane", 0.0)))
	m.set_shader_parameter("seed", float(st.get("seed", 0.0)))
	m.set_shader_parameter("night", 1.0 if bool(st.get("night", false)) else 0.0)
	# the desktop renderer draws real reflections and real lamp light: the painted-on stand-ins are for the phone only
	m.set_shader_parameter("faked_light", 0.0 if RenderingServer.get_current_rendering_method() == "forward_plus" else 1.0)
	m.set_shader_parameter("dirt", 1.0 if bool(st.get("dirt", false)) else 0.0)
	m.set_shader_parameter("paint_on", 1.0 if bool(st.get("paint", true)) else 0.0)
	m.set_shader_parameter("width_from_uv2", 1.0 if bool(st.get("width_uv2", false)) else 0.0)
	m.set_shader_parameter("unit_uv", 1.0 if bool(st.get("unit_uv", false)) else 0.0)
	m.set_shader_parameter("uv_along", float(st.get("along", 10.0)))
	if st.has("neon"):
		var nn: Array = st.neon
		m.set_shader_parameter("neon_a", Vector3((nn[0] as Color).r, (nn[0] as Color).g, (nn[0] as Color).b))
		m.set_shader_parameter("neon_b", Vector3((nn[1] as Color).r, (nn[1] as Color).g, (nn[1] as Color).b))
	var tint: Color = st.get("tint", Color.WHITE)
	m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	if bool(st.get("dirt", false)) and ResourceLoader.exists(DIR + "rocky_trail_diff.jpg"):
		m.set_shader_parameter("grain", load(DIR + "rocky_trail_diff.jpg"))
		m.set_shader_parameter("grain_n", load(DIR + "rocky_trail_nor.jpg"))
		m.set_shader_parameter("grain_arm", load(DIR + "rocky_trail_arm.jpg"))
		m.set_shader_parameter("has_grain", 1.0)
	elif ResourceLoader.exists(DIR + "asphalt_02_diff.jpg"):
		m.set_shader_parameter("grain", load(DIR + "asphalt_02_diff.jpg"))
		m.set_shader_parameter("grain_n", load(DIR + "asphalt_02_nor.jpg"))
		m.set_shader_parameter("grain_arm", load(DIR + "asphalt_02_arm.jpg"))
		m.set_shader_parameter("has_grain", 1.0)
	_cache[key] = m
	return m

## the same surface for a road whose mesh has no road UV: across = world x - `centre_x`, along = world z (a box road
## running along z, as the city avenue is built)
static func material_world(style := "city", opts := {}) -> ShaderMaterial:
	var o := opts.duplicate()
	o["world"] = true
	var m := material(style, o).duplicate() as ShaderMaterial
	# a road along z (across = x - centre_x), or with "axis": "x" a road along x (across = z - centre_x)
	m.set_shader_parameter("use_world", 2.0 if String(opts.get("axis", "z")) == "x" else 1.0)
	m.set_shader_parameter("centre_x", float(opts.get("centre_x", 0.0)))
	return m

static func shader() -> Shader:
	if _shader:
		return _shader
	_shader = Shader.new()
	_shader.code = CODE
	return _shader

const CODE := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float has_grain = 0.0;
uniform float half_w = 7.0;
uniform float lanes = 2.0;
uniform float centre_mode = 2.0;
uniform float dash_len = 3.0;
uniform float gap_len = 9.0;
uniform float edge_lines = 1.0;
uniform float line_w = 0.15;
uniform float wear = 0.5;
uniform float tone = 0.09;
uniform float racing = 0.0;
uniform float wet = 0.0;
uniform float wet_lane = 0.0;   // the owner's Dec 26 plan: damp sheen at the kerb and the centre line, DRY tyre tracks between (0 = off)
uniform float seed = 0.0;
uniform vec3 tint = vec3(1.0);
uniform float use_world = 0.0;
uniform float centre_x = 0.0;
uniform float night = 0.0;
// 0: the surface only (a road whose paint is laid as its own geometry); 1: the kit draws the markings
uniform float paint_on = 1.0;
// 1: each vertex carries its road's half width in UV2.x (one material for roads of many widths)
uniform float width_from_uv2 = 0.0;
// 1: the owner's road builder's UV (scripts/roads/road_spline_builder.gd): u 0..1 across, v = distance / `uv_along`
uniform float unit_uv = 0.0;
uniform float uv_along = 10.0;
// the colours of the night's lights smeared in the wet (no screen-space reflections on the phone renderer)
uniform vec3 neon_a = vec3(1.0, 0.25, 0.65);
uniform vec3 neon_b = vec3(0.2, 0.8, 1.0);
uniform float dirt = 0.0;
uniform float faked_light = 1.0;
// the weather on the road (owner, Dec 25 18:21: road_weather_compat, rain ripples, snow tire tracks — his code, with the
// kit's own fbm standing in for his noise_tex): all 0 = the road as before
uniform float rain_rate = 0.0;                         // rain falling now: rings in the puddles
uniform vec2 wind_dir = vec2(0.85, 0.52);
uniform float wind_speed = 3.0;
uniform float snow_amount = 0.0;
uniform vec3 snow_color : source_color = vec3(0.84, 0.88, 0.93);
uniform float snow_roughness = 0.86;
uniform sampler2D track_tex : hint_default_black, filter_linear_mipmap;
uniform float has_tracks = 0.0;
uniform vec2 track_origin = vec2(0.0);
uniform float track_world_size = 128.0;
uniform float track_carve_strength = 0.85;
varying vec3 wpos;

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 17.13) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vnoise(p) * 0.55 + vnoise(p * 2.03 + 7.1) * 0.3 + vnoise(p * 4.11 + 3.7) * 0.15; }

// the owner's rain-impact rings (water_rain_ripples), as given
vec2 rain_ripple_normal(vec2 world_xz, float time, float intensity, vec2 wdir, float wspeed) {
	vec2 p = world_xz * 1.35 + wdir * (time * wspeed * 0.04);
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5;
	float h = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
	float h2 = fract(sin(dot(cell, vec2(269.5, 183.3))) * 43758.5453);
	vec2 center = (vec2(h, h2) - 0.5) * 0.55;
	float dist = length(f - center);
	float phase = fract(time * (0.9 + h * 0.8) + h2);
	float radius = phase * 0.55;
	float ring_band = exp(-pow((dist - radius) * 26.0, 2.0));
	float fade = (1.0 - phase) * smoothstep(0.55, 0.0, dist);
	vec2 dir = normalize(f - center + vec2(0.0001));
	float wave = sin((dist - radius) * 48.0) * ring_band * fade;
	return dir * wave * intensity;
}

// a painted band from a to b across (metres), anti-aliased
float band(float x, float a, float b) {
	float w = max(fwidth(x), 0.001);
	return smoothstep(a - w, a + w, x) * (1.0 - smoothstep(b - w, b + w, x));
}
// a dash pattern along y: 1 on the dashes
float dashes(float y, float on, float off) {
	float m = mod(y, on + off);
	float w = max(fwidth(y), 0.001);
	return smoothstep(0.0 - w, 0.0 + w, m) * (1.0 - smoothstep(on - w, on + w, m));
}

void fragment() {
	vec2 rp = UV;
	if (use_world > 0.5 && use_world < 1.5) { rp = vec2(wpos.x - centre_x, wpos.z); }
	if (use_world > 1.5) { rp = vec2(wpos.z - centre_x, wpos.x); }
	if (unit_uv > 0.5) { rp = vec2((UV.x - 0.5) * 2.0 * half_w, UV.y * uv_along); }
	float x = rp.x;
	float y = rp.y;
	float ax = abs(x);
	float HW = half_w;
	if (width_from_uv2 > 0.5 && UV2.x > 0.0) { HW = UV2.x; }
	vec2 wp = wpos.xz;

	// ---- asphalt: the real grain at true scale, broken by big swells so it never repeats
	vec3 g = has_grain > 0.5 ? texture(grain, wp * 0.33).rgb : vec3(0.5);
	vec3 g2 = has_grain > 0.5 ? texture(grain, wp * 0.071 + 0.37).rgb : vec3(0.5);
	float lum = dot(mix(g, g2, 0.35), vec3(0.333));
	float swell = fbm(wp * 0.025);
	vec3 base = vec3(tone) * tint * (0.5 + 1.0 * lum) * (0.82 + 0.36 * swell);
	float rough = has_grain > 0.5 ? texture(grain_arm, wp * 0.33).g : 0.85;
	// a little sheen toward the sun, as sunlit asphalt has (Forza, GTA)
	rough = mix(0.6, 0.86, rough);

	if (dirt > 0.5) {
		// packed earth: the trail's own colour and grain, ruts wandering down each wheel line, damp and dark in them,
		// gravel scattered toward the verges
		vec3 earth = (has_grain > 0.5 ? texture(grain, wp * 0.25).rgb : vec3(0.5)) * vec3(0.95, 0.82, 0.66) * tint;
		earth *= 0.85 + 0.3 * swell;
		float wob = (fbm(vec2(y * 0.03, 3.0)) - 0.5) * 1.6;
		float rut = 0.0;
		for (float s = -1.0; s < 1.5; s += 2.0) {
			rut = max(rut, exp(-pow((x - wob - s * 0.95) / 0.28, 2.0)));
		}
		rut *= 0.6 + 0.4 * fbm(vec2(x * 0.7, y * 0.2));
		float gravel = smoothstep(0.62, 0.7, vnoise(wp * 9.0)) * smoothstep(HW * 0.35, HW, ax);
		vec3 dcol = mix(earth, earth * vec3(0.55, 0.48, 0.42), rut);
		dcol = mix(dcol, vec3(0.55, 0.53, 0.5), gravel * 0.5);
		if (ax > HW) { dcol = mix(dcol, dcol * vec3(0.85, 0.95, 0.75), 0.5); }
		float dpuddle = smoothstep(0.6, 0.72, fbm(wp * 0.08)) * wet * rut;
		ALBEDO = dcol * mix(1.0, 0.6, clamp(wet * 0.6 + dpuddle, 0.0, 1.0));
		ROUGHNESS = mix(0.95, 0.15, dpuddle);
		if (has_grain > 0.5) {
			NORMAL_MAP = texture(grain_n, wp * 0.25).xyz;
			NORMAL_MAP_DEPTH = 1.3 * (1.0 - rut * 0.5);
		}
	} else {

	// resurfaced patches: rectangles of newer, blacker asphalt with crisp seams, here and there
	vec2 cell = vec2(floor(y / 23.0), floor((x + 40.0) / 3.5));
	float pr = hash(cell + 3.0);
	if (pr > 0.86 - wear * 0.12) {
		vec2 c = vec2((fract(y / 23.0) - 0.5) * 23.0, fract((x + 40.0) / 3.5) - 0.5);
		float inside = step(abs(c.x), 4.0 + 6.0 * hash(cell + 9.0)) * step(abs(c.y), 0.42);
		base = mix(base, base * 0.62, inside);
		rough = mix(rough, 0.9, inside);
	}
	// sealed cracks: thin dark tar lines following the noise's ridges
	float cr = abs(fbm(wp * 0.35 + 11.0) - 0.5);
	float crack = (1.0 - smoothstep(0.0, 0.012 + 0.01 * wear, cr)) * smoothstep(0.45, 0.65, fbm(wp * 0.05 + 2.0)) * wear;
	base *= 1.0 - 0.55 * crack;

	// ---- the lanes: each lane's two wheel tracks polished darker and smoother, an oil drip down the middle
	float lane_w = HW / max(lanes, 1.0);
	float track_dark = 0.0;
	float oil = 0.0;
	if (racing > 0.5) {
		// the circuit's racing line: rubbered black and smoother in a broad band, swinging across with the corners
		float line_x = (fbm(vec2(y * 0.004, 1.0)) - 0.5) * HW * 1.2;
		track_dark = exp(-pow((x - line_x) / (HW * 0.35), 2.0)) * 0.55;
	} else if (centre_mode > 2.5) {
		// lanes all one way (a highway carriageway): lanes across the whole width
		float lw = HW * 2.0 / max(lanes, 1.0);
		float lc = mod(x + HW, lw) - lw * 0.5;
		track_dark = (exp(-pow((abs(lc) - 0.9) / 0.32, 2.0))) * 0.42;
		oil = exp(-pow(lc / 0.35, 2.0)) * 0.3;
	} else {
		float lc = mod(ax, lane_w) - lane_w * 0.5;
		track_dark = (exp(-pow((abs(lc) - 0.9) / 0.32, 2.0))) * 0.42;
		oil = exp(-pow(lc / 0.35, 2.0)) * 0.3 * (0.5 + 0.5 * vnoise(vec2(x * 0.5, y * 0.3)));
	}
	track_dark *= (0.55 + 0.45 * wear);
	base *= 1.0 - track_dark * 0.45 - oil * 0.25;
	rough -= track_dark * 0.28 + oil * 0.3;

	// grime toward the edges and on the shoulders past the edge line
	float edge_d = HW - ax;
	base *= mix(1.0, 0.8, (1.0 - smoothstep(0.0, 0.8, edge_d)) * wear);
	// the shoulder past the edge line: loose gravel and grit, lighter and rougher
	if (ax > HW) {
		float grit = vnoise(wp * 7.0);
		base = mix(base * 1.15 + vec3(0.03), vec3(0.32, 0.3, 0.27) * (0.7 + 0.6 * grit), smoothstep(HW, HW + 1.5, ax) * 0.7);
		rough = 0.95;
	}

	// ---- the paint, worn where the tyres run
	float paint = 0.0;
	vec3 paint_col = vec3(0.86, 0.86, 0.82);
	float yel = 0.0;
	if (edge_lines > 0.5) {
		float e = band(ax, HW - 0.3 - line_w, HW - 0.3);
		paint = max(paint, e);
		// a one-way carriageway's inside (left) edge line is yellow (the owner's coastal highway reference)
		if (centre_mode > 2.5 && centre_mode < 3.5 && x > 0.0) { yel = max(yel, e); }
	}
	if (centre_mode > 0.5 && centre_mode < 1.5) {
		float c = band(x, -line_w * 0.5, line_w * 0.5) * dashes(y, dash_len, gap_len);
		paint = max(paint, c); yel = max(yel, c);
	} else if (centre_mode > 1.5 && centre_mode < 2.5) {
		float c = band(ax, 0.1, 0.1 + line_w);
		paint = max(paint, c); yel = max(yel, c);
	} else if (centre_mode > 3.5) {
		paint = max(paint, band(x, -line_w * 0.5, line_w * 0.5));
	}
	// lane dashes between lanes (both sides of a two-way road; across a one-way carriageway)
	if (lanes > 1.5) {
		if (centre_mode > 2.5 && centre_mode < 3.5) {
			float lw = HW * 2.0 / lanes;
			float k = mod(x + HW + lw * 0.5, lw) - lw * 0.5;
			float inner = step(lw * 0.5, HW - ax);
			paint = max(paint, band(k, -line_w * 0.5, line_w * 0.5) * dashes(y, dash_len, gap_len) * inner);
		} else {
			float k2 = mod(ax + lane_w * 0.5, lane_w) - lane_w * 0.5;
			float inner = step(lane_w * 0.5, ax) * step(ax, HW - lane_w * 0.5);
			paint = max(paint, band(k2, -line_w * 0.5, line_w * 0.5) * dashes(y, dash_len, gap_len) * inner);
		}
	}
	// worn: the paint flakes in the grain, and fades where the wheel tracks cross it
	float flake = smoothstep(0.25, 0.6, fbm(wp * 3.1) + 0.45 - wear * 0.35);
	paint *= flake * (1.0 - track_dark * 0.6) * paint_on;
	paint_col = mix(paint_col, vec3(0.9, 0.66, 0.1), yel);
	vec3 col = mix(base, paint_col * (0.85 + 0.15 * lum), paint);
	rough = mix(rough, 0.55, paint);

	// ---- wet: darker, glossy, puddles in the low spots that mirror the lights
	float puddle = smoothstep(0.58, 0.7, fbm(wp * 0.06 + 5.0) * 0.75 + fbm(wp * 0.21) * 0.35) * wet;
	float damp = clamp(wet * 0.75 + puddle, 0.0, 1.0);
	col *= mix(1.0, 0.55, damp * (1.0 - paint * 0.5));
	rough = mix(rough, 0.06, max(puddle, wet * 0.55));

	// ---- damp lane band (cheap on Intel integrated: no reflections, only darker + glossier where cars do not run)
	if (wet_lane > 0.0) {
		float lat = clamp(ax / HW, 0.0, 1.0);
		float band_m = smoothstep(0.62, 0.95, lat) * 0.9 + (1.0 - smoothstep(0.0, 0.1, lat)) * 0.6;
		float lw = wet_lane * band_m * (1.0 - clamp(track_dark * 1.2, 0.0, 0.85)) * (0.55 + 0.45 * fbm(wp * 0.15 + 9.0));
		col *= mix(1.0, 0.68, lw * (1.0 - paint * 0.6));
		rough = mix(rough, 0.16, clamp(lw * 0.85, 0.0, 1.0));
	}

	// ---- snow (his road_weather_compat): clumped drifts over the asphalt and the paint, packed ruts where wheels ran
	float snow_mask = 0.0;
	if (snow_amount > 0.001) {
		float n_snow = fbm(wp * 0.12 + vec2(17.3, 9.1)) * 0.7 + fbm(wp * 0.9) * 0.3;
		float s_thresh = mix(0.88, 0.18, snow_amount);
		snow_mask = smoothstep(s_thresh - 0.16, s_thresh + 0.14, n_snow) * clamp(snow_amount * 1.35, 0.0, 1.0);
	}
	float track_mask = 0.0;
	if (has_tracks > 0.5 && snow_mask > 0.0) {
		vec2 track_uv = (wpos.xz - track_origin) / track_world_size + vec2(0.5);
		float in_bounds = step(0.0, track_uv.x) * step(track_uv.x, 1.0) * step(0.0, track_uv.y) * step(track_uv.y, 1.0);
		track_mask = texture(track_tex, track_uv).r * in_bounds * track_carve_strength;
	}
	puddle *= (1.0 - snow_mask * 0.85);
	vec3 packed_snow_col = mix(snow_color, col * 0.65, 0.65);
	col = mix(col, snow_color, snow_mask);
	col = mix(col, packed_snow_col, snow_mask * track_mask);
	rough = mix(rough, snow_roughness, snow_mask);
	rough = mix(rough, mix(snow_roughness, 0.58, 0.7), track_mask * snow_mask);

	ALBEDO = col;
	// road paint carries glass beads: at night it throws the headlights back (a faint glow keeps the lines readable)
	EMISSION = paint_col * paint * night * 0.55;
	// night: the street lamps' warm pools on the road, one every 30 m on alternate sides (Need for Speed's lit streets)
	if (night > 0.5 && faked_light > 0.5) {
		float sd = x > 0.0 ? 1.0 : -1.0;
		float ph = mod(y + (sd > 0.0 ? 15.0 : 0.0), 30.0) - 15.0;
		float pool = exp(-ph * ph / 72.0) * exp(-pow(ax - HW * 0.7, 2.0) / (2.0 * pow(HW * 0.45, 2.0)));
		EMISSION += vec3(1.0, 0.62, 0.3) * pool * 0.16 * (1.0 - paint);
		// in the wet each lamp stretches into a long bright streak toward the camera
		float streak = exp(-pow(x - sd * (HW - 1.2), 2.0) / 0.5) * exp(-ph * ph / 400.0);
		EMISSION += vec3(1.0, 0.7, 0.4) * streak * wet * 0.9;
	}
	// the neon's long vertical smears in the wet, strongest in the puddles: streaks down the road, swapping colour
	if (night > 0.5 && wet > 0.0 && faked_light > 0.5) {
		float streak = pow(vnoise(vec2(x * 0.9, y * 0.015)), 4.0) * 1.6;
		vec3 nc = mix(neon_a, neon_b, step(0.5, vnoise(vec2(x * 0.15 + 3.0, y * 0.004))));
		float lamp = pow(max(0.0, sin(y * 0.105)), 18.0) * smoothstep(HW * 0.2, HW, ax);
		EMISSION += (nc * streak + vec3(1.0, 0.78, 0.5) * lamp * 0.6) * (wet * 0.35 + puddle * 1.2) * 0.45;
	}
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	SPECULAR = mix(0.45, 0.8, damp) * (1.0 - snow_mask * 0.5);
	vec3 flat_n = vec3(0.5, 0.5, 1.0);
	vec3 n_out = has_grain > 0.5 ? mix(texture(grain_n, wp * 0.33).xyz, flat_n, clamp(puddle * 1.2 + paint * 0.4, 0.0, 1.0)) : flat_n;
	// rain rings in the puddles, near the camera only (far ones would sparkle into noise down the avenue)
	float cam_dist = length(CAMERA_POSITION_WORLD - wpos);
	float ripple_dist_fade = 1.0 - smoothstep(10.0, 42.0, cam_dist);
	if (rain_rate > 0.05 && ripple_dist_fade > 0.01 && puddle > 0.01) {
		vec2 r1 = rain_ripple_normal(wpos.xz, TIME, 0.55 * rain_rate, wind_dir, wind_speed);
		vec2 r2 = rain_ripple_normal(wpos.xz * 0.62 + vec2(13.7, -5.2), TIME * 0.83, 0.45 * rain_rate, wind_dir, wind_speed);
		vec2 ripple_xy = (r1 + r2) * puddle * ripple_dist_fade;
		vec3 ripple_n = normalize(vec3(ripple_xy.x, ripple_xy.y, 1.0)) * 0.5 + 0.5;
		n_out = mix(n_out, ripple_n, 0.45 * puddle);
	}
	n_out = mix(n_out, flat_n, snow_mask * 0.7);
	if (has_grain > 0.5 || rain_rate > 0.05 || snow_mask > 0.0) {
		NORMAL_MAP = n_out;
		NORMAL_MAP_DEPTH = mix(1.0, 0.25, snow_mask);
	}
	}
}
"""

# --------------------------------------------------------------------------------------------- dressing
## the reflective road studs along a road: `points` world positions (on the lane lines) and the road's direction at each
## (`dirs`); white on the lane lines, amber at the edges. One multimesh; lit (emissive) at night, plain by day.
static func studs(points: Array, dirs: Array, night := true, amber := false) -> MultiMeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 0.04, 0.1)
	var mat := StandardMaterial3D.new()
	var c := Color(1.0, 0.72, 0.2) if amber else Color(0.92, 0.95, 1.0)
	mat.albedo_color = c
	mat.roughness = 0.2
	if night:
		mat.emission_enabled = true
		mat.emission = c
		mat.emission_energy_multiplier = 1.6
	bm.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bm
	mm.instance_count = points.size()
	for i in points.size():
		var f: Vector3 = dirs[i]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), points[i] + Vector3(0, 0.05, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 260.0
	return mi

## an overhead sign gantry across a road `width` wide at `t` (x across, z along the road, origin on the road's centre):
## two steel legs, a truss, and one green sign per line of `signs` ([[top line, bottom line], ...]) spread across it.
static func gantry(t: Transform3D, width: float, signs: Array, night := false) -> Node3D:
	var root := Node3D.new()
	root.transform = t
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.55, 0.57, 0.6)
	steel.metallic = 0.7
	steel.roughness = 0.35
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.0, 0.36, 0.2)
	green.roughness = 0.4
	if night:
		green.emission_enabled = true
		green.emission = Color(0.0, 0.3, 0.16)
		green.emission_energy_multiplier = 0.6
	var span := width + 4.0
	for s: float in [-1.0, 1.0]:
		_part(root, Vector3(0.6, 7.6, 0.6), Vector3(s * span * 0.5, 3.8, 0), steel)
		_part(root, Vector3(1.4, 0.4, 1.4), Vector3(s * span * 0.5, 0.2, 0), steel)
	for h: float in [6.6, 7.6]:
		_part(root, Vector3(span, 0.25, 0.25), Vector3(0, h, -0.4), steel)
		_part(root, Vector3(span, 0.25, 0.25), Vector3(0, h, 0.4), steel)
	var n := maxi(signs.size(), 1)
	var sw := minf((width - 1.0) / n, 8.0)
	for i in signs.size():
		var cx := -width * 0.5 + (i + 0.5) * width / n
		_part(root, Vector3(sw, 2.6, 0.12), Vector3(cx, 7.1, 0.55), green)
		var white := StandardMaterial3D.new()
		white.albedo_color = Color(0.95, 0.95, 0.95)
		_part(root, Vector3(sw - 0.2, 0.06, 0.13), Vector3(cx, 8.27, 0.56), white)
		_part(root, Vector3(sw - 0.2, 0.06, 0.13), Vector3(cx, 5.93, 0.56), white)
		var lines: Array = signs[i]
		for j in lines.size():
			var l := Label3D.new()
			l.text = String(lines[j])
			l.font_size = 72 if j == 0 else 56
			l.pixel_size = 0.01
			l.modulate = Color(1, 1, 1)
			l.outline_size = 0
			l.double_sided = false
			l.position = Vector3(cx, 7.55 - j * 0.85, 0.62)
			l.rotation.y = PI
			root.add_child(l)
	return root

static func _part(root: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

## zebra stripes across a road `width` wide at `t` (x across, z along): 0.5 m bars 0.5 m apart, 3 m deep
static func crosswalk(t: Transform3D, width: float, depth := 3.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var x := -width * 0.5 + 0.4
	while x + 0.5 < width * 0.5 - 0.3:
		for v in [Vector3(x, 0.03, -depth * 0.5), Vector3(x + 0.5, 0.03, -depth * 0.5), Vector3(x, 0.03, depth * 0.5),
				Vector3(x + 0.5, 0.03, -depth * 0.5), Vector3(x + 0.5, 0.03, depth * 0.5), Vector3(x, 0.03, depth * 0.5)]:
			st.add_vertex(v)
		x += 1.0
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _paint_mat()
	mi.transform = t
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## a stop bar across half a road (the approaching side) at `t`
static func stop_line(t: Transform3D, half_width: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(half_width - 0.3, 0.02, 0.45)
	mi.mesh = bm
	mi.material_override = _paint_mat()
	mi.transform = Transform3D(t.basis, t.origin + t.basis.x * (half_width * 0.5) + Vector3(0, 0.03, 0))
	return mi

static var _paint: StandardMaterial3D
static func _paint_mat() -> StandardMaterial3D:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.albedo_color = Color(0.88, 0.88, 0.84)
		_paint.roughness = 0.55
	return _paint
