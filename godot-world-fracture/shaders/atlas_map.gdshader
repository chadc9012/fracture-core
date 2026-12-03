shader_type canvas_item;
// The Map page's default look (owner, Dec 3: "all the maps look like shit compared to the other big games"): a stylised
// cartographic atlas drawn on the GPU from the map's baked data — R land cover, G hill shade, B water depth — plus the
// 257² height grid. What the big games' maps do and the old slate recolour did not: each biome its own colour, relief you
// can read (hill shade + contour lines, an index line every fifth), water with depth bands and a bright shoreline,
// land edges that pop, and a gentle vignette-free darkening so the HUD and icons sit on top. Noise keys to world metres.

uniform vec3 pal[32];
uniform vec4 bounds = vec4(0.0, 0.0, 1000.0, 0.0);   // x0, z0, span
uniform sampler2D hmap : filter_nearest, repeat_disable;
uniform vec3 hrange = vec3(0.0, 1.0, 257.0);         // lo, hi, n (cells per side)
uniform float contour_m = 4.0;                       // metres between contour lines
uniform float px_per_m = 1.0;                        // zoom: contours fade out when you are zoomed far out
uniform float tex_px = 1536.0;
uniform int i_deep; uniform int i_sea; uniform int i_shallow; uniform int i_lake; uniform int i_river; uniform int i_reef;
uniform int i_snow; uniform int i_ice; uniform int i_lava; uniform int i_magma;
uniform int i_forest; uniform int i_dense; uniform int i_marsh; uniform int i_meadow; uniform int i_grass; uniform int i_scrub;
uniform int i_desert; uniform int i_dunes; uniform int i_sandstone; uniform int i_wash; uniform int i_rock; uniform int i_cliff; uniform int i_basalt;
uniform int i_dirt; uniform int i_crop; uniform int i_beach; uniform int i_urban; uniform int i_paved; uniform int i_town;

float hash2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), s = f * f * (3.0 - 2.0 * f);
	float a = hash2(i), b = hash2(i + vec2(1, 0)), c = hash2(i + vec2(0, 1)), d = hash2(i + vec2(1, 1));
	return mix(mix(a, b, s.x), mix(c, d, s.x), s.y);
}
float elev_at(ivec2 ij) {
	int n = int(hrange.z);
	ij = clamp(ij, ivec2(0), ivec2(n - 1));
	vec4 t = texelFetch(hmap, ij, 0);
	float q = (floor(t.r * 255.0 + 0.5) * 256.0 + floor(t.g * 255.0 + 0.5)) / 65535.0;
	return mix(hrange.x, hrange.y, q);
}
float elev(vec2 uv) {
	float n = hrange.z;
	vec2 p = uv * (n - 1.0);
	ivec2 i0 = ivec2(floor(p));
	vec2 f = fract(p);
	float a = elev_at(i0), b = elev_at(i0 + ivec2(1, 0)), c = elev_at(i0 + ivec2(0, 1)), d = elev_at(i0 + ivec2(1, 1));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
bool is_water(int cv) { return cv == i_deep || cv == i_sea || cv == i_shallow || cv == i_lake || cv == i_river || cv == i_reef; }
int cover_at(sampler2D t, vec2 uv) { return int(round(texture(t, uv).r * 255.0)); }

void fragment() {
	vec4 d = texture(TEXTURE, UV);
	int cover = int(round(d.r * 255.0));
	float shade = d.g * 255.0 / 252.0;
	float depth = d.b * 255.0 / 6.0;
	vec2 w = bounds.xy + UV * bounds.z;
	vec3 c = pal[clamp(cover, 0, 31)];
	bool water = is_water(cover);
	float px = max(1.0 / tex_px, fwidth(UV.x) * 0.9);     // a texel, or a screen pixel when zoomed out
	if (water) {
		// depth bands: lighter shallows, deep navy, a faint swell
		float k = smoothstep(0.0, 36.0, depth);
		c = mix(c * 1.25, c * 0.55, k);
		float band = step(0.5, fract(depth / 8.0)) * 0.035;
		c += vec3(band * 0.6, band, band * 1.3);
		c += vec3(0.01, 0.015, 0.02) * (vnoise(w * 0.06) - 0.5);
	} else {
		// relief: hill shade, strengthened, and a little lift on high ground
		c *= (0.5 + shade * 0.9) * 0.86;
		float h = elev(UV);
		float up = clamp((h - hrange.x) / max(0.001, hrange.y - hrange.x), 0.0, 1.0);
		c = mix(c, c * 1.18 + vec3(0.03, 0.03, 0.025), up * 0.5);
		c += vec3(0.02) * (hash2(floor(w * 1.3)) - 0.5);
		// surface texture by cover (owner, Dec 3: "maps still need texture touch up"): broad mottling always, fine grain as you zoom in
		float fine = smoothstep(0.3, 1.3, px_per_m);
		float broad = vnoise(w * 0.035) - 0.5;
		float mid = vnoise(w * 0.14) - 0.5;
		float grain = hash2(floor(w * 2.2)) - 0.5;
		if (cover == i_forest || cover == i_dense || cover == i_marsh) {
			float crown = vnoise(w * 0.55);
			float crown2 = vnoise(w * 1.3 + 17.0);
			c *= 1.0 + (broad * 0.35 + (crown - 0.5) * 0.5 * fine + (crown2 - 0.5) * 0.3 * fine);
			if (crown < 0.3) c *= mix(1.0, 0.78, fine);          // gaps between the crowns
		} else if (cover == i_meadow || cover == i_grass || cover == i_scrub || cover == i_crop) {
			float blades = vnoise(vec2(w.x * 0.9, w.y * 0.25));
			c *= 1.0 + broad * 0.4 + mid * 0.25 + (blades - 0.5) * 0.22 * fine;
			c += vec3(0.04, 0.035, 0.0) * grain * fine;
		} else if (cover == i_desert || cover == i_dunes || cover == i_sandstone || cover == i_wash || cover == i_beach) {
			float rip = sin(w.x * 0.45 + w.y * 0.28 + vnoise(w * 0.03) * 9.0);
			c *= 1.0 + broad * 0.3 + rip * 0.05 * fine;
			c += vec3(0.04, 0.03, 0.02) * grain * fine;
		} else if (cover == i_rock || cover == i_cliff || cover == i_basalt || cover == i_dirt) {
			float strata = vnoise(vec2(w.x * 0.05, w.y * 0.5));
			c *= 1.0 + broad * 0.35 + (strata - 0.5) * 0.28 + mid * 0.3 * fine;
			c *= 1.0 - 0.18 * step(0.82, hash2(floor(w * 0.9))) * fine;     // pits and fissures
		} else if (cover == i_snow || cover == i_ice) {
			c *= 1.0 + broad * 0.14 + mid * 0.08;
			c += vec3(0.05, 0.06, 0.07) * step(0.93, hash2(floor(w * 3.0))) * fine;     // sparkle
		} else if (cover == i_urban || cover == i_paved || cover == i_town) {
			// a faint block grid and slab seams
			vec2 gq = abs(fract(w / 24.0) - 0.5);
			c *= 1.0 - 0.07 * smoothstep(0.46, 0.5, max(gq.x, gq.y)) * fine + grain * 0.05 * fine;
		}
		if (cover == i_lava || cover == i_magma) {
			float v = 1.0 - abs(vnoise(w * 0.18) * 2.0 - 1.0);
			c = mix(c * 0.6, vec3(1.0, 0.7, 0.25), smoothstep(0.78, 0.97, v));
		}
		// contour lines (fade with zoom: none when the whole land is on screen)
		float fade = smoothstep(0.7, 1.8, px_per_m);
		if (fade > 0.0 && cover != i_snow && cover != i_ice) {
			float e = h / contour_m;
			float g = fwidth(e);
			float line = 1.0 - smoothstep(0.0, max(g, 0.001) * 1.1, abs(fract(e + 0.5) - 0.5));
			float idx = 1.0 - smoothstep(0.0, max(g, 0.001) * 1.6, abs(fract(e / 5.0 + 0.5) - 0.5) * 5.0);
			c = mix(c, c * 0.5, line * 0.4 * fade);
			c = mix(c, c * 0.36, idx * 0.5 * fade);
		}
	}
	// the coast: a bright line on the water side, a dark one on the land side, wherever land meets water
	bool nw = is_water(cover_at(TEXTURE, UV + vec2(px, 0.0))) || is_water(cover_at(TEXTURE, UV - vec2(px, 0.0))) || is_water(cover_at(TEXTURE, UV + vec2(0.0, px))) || is_water(cover_at(TEXTURE, UV - vec2(0.0, px)));
	bool nl = !is_water(cover_at(TEXTURE, UV + vec2(px, 0.0))) || !is_water(cover_at(TEXTURE, UV - vec2(px, 0.0))) || !is_water(cover_at(TEXTURE, UV + vec2(0.0, px))) || !is_water(cover_at(TEXTURE, UV - vec2(0.0, px)));
	if (water && nl) c = mix(c, vec3(0.62, 0.88, 0.95), 0.75);
	if (!water && nw) c = mix(c, c * 0.45, 0.6);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
