shader_type spatial;
// The ground of a region's 3D view: coloured from the map's baked data (R the land cover) with the satellite palette, lit by
// the scene (so no baked hill shade), with close-up grain, forest crowns, dune ripples, glowing lava and crystal, and wet
// city streets at night. World metres drive the noise so it never swims.
render_mode cull_back;

uniform sampler2D data_tex : filter_nearest, repeat_disable;
uniform vec3 pal[32];
uniform vec4 bounds = vec4(0.0, 0.0, 1000.0, 0.0); // x0, z0, span (world metres)
uniform float wet = 0.0; // night rain in the cities
uniform int i_forest; uniform int i_dense; uniform int i_marsh; uniform int i_meadow; uniform int i_grass; uniform int i_scrub;
uniform int i_desert; uniform int i_dunes; uniform int i_sandstone; uniform int i_wash; uniform int i_lava; uniform int i_magma;
uniform int i_urban; uniform int i_paved; uniform int i_town; uniform int i_snow; uniform int i_ice; uniform int i_crystal; uniform int i_rift;
uniform int i_ash = -1; uniform int i_basalt = -1;
uniform int i_dirt = -1; uniform int i_crop = -1;
uniform vec3 tint = vec3(1.0); // the region's earth (the Wastelands' red ground)
uniform float embers = 0.0; // smouldering specks in the ash (Ember Peaks at night)
uniform float bog = 0.0;
uniform float sea = 0.0; // the sea floor (Thalassia): ripples, silt, shell flecks, rock strata, caustics
// contact shadow under buildings and set pieces (realism pass, Nov 24): a soft occlusion map over the region (region_3d
// `_contact_occlusion`), white open sky to dark under a footprint — the towers stood on the ground like boxes set on a table
uniform sampler2D occ_tex : filter_linear, repeat_disable, hint_default_white;
uniform float occ_amt = 0.0;
// the land's own shadow from the sun, swept once over the height grid (region_3d.gd _terrain_sun_shadow): 1 lit, 0 shade
uniform sampler2D sun_tex : filter_linear, repeat_disable, hint_default_white;
uniform float sun_n = 2.0;
uniform float sun_on = 0.0;
// bounce light off the region's own big source (Ember's lava, a snowfield, the sand): the engine's ambient comes out at a
// small fraction of the style's figure on this renderer, so ground out of the sun (the land's own shadow, a slope turned
// away) went near black, where every board's shade is lit and readable. Added to the ground's colour, under its occlusion.
uniform vec3 fill_light = vec3(0.0);
varying float sun_vis;
varying float spec_v;
// the 3D grass field's reach round the camera (grass_field.gd; 0 = none): inside it the sward's ground is the dark soil and
// thatch between the blades (owner, Dec 25: "Give grass dark roots, dark ground"), fading back to the painted sward
// where the blades melt away
uniform float grass_near = 0.0;
uniform float lush_amt = 0.0;   // the green lands' fuller sward (region_3d.gd LUSH, Jan 2): fewer dry swathes and bare spots
// the beaches (scripts/world/beaches.gd, owner Dec 3: "think aruba Miami beach California Jamaica"): the sand mask over
// the region (1 sand … 0 none), the land's sand colour, the sea's level for the wet tide line
uniform sampler2D shore_tex : filter_linear, repeat_disable, hint_default_black;
uniform float shore_on = 0.0;
uniform vec3 sand_col = vec3(0.88, 0.8, 0.62);
uniform float water_y = -2.5;
// the owner's beach_shore recipe (Dec 5): how far up the swash darkens the sand, and the tint it darkens to
uniform float wet_band_height = 1.35;   // the owner's Dec 6 shoreline shader (his Dec 5 presets set 0.16–0.45)
uniform float wash_amplitude = 0.25;
uniform float wash_speed = 1.15;
uniform vec3 seabed_albedo : source_color = vec3(0.42, 0.36, 0.26);
uniform vec3 wet_sand_tint : source_color = vec3(0.46, 0.42, 0.36);
uniform vec3 wet_tint_mult = vec3(0.7, 0.67, 0.64); // the Shrouded Swamps: standing water through the marsh and the drowned forest

// real ground detail (Poly Haven CC0, textures/terrain_detail.jpg: a 4x2 atlas imported as one texture array, 512 px a layer):
// 0 forest floor, 1 mud and leaves, 2 sand, 3 burned ground, 4 rocky trail, 5 dirty concrete, 6 rock wall, 7 gravel concrete.
// It modulates the palette (each layer's own mean divided out) so the regions' tuned colours stay and the surface gains a
// real grain, at two scales so it never repeats visibly; steep ground goes to rock.
uniform sampler2DArray detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float detail_on = 0.0;
uniform vec3 detail_mean[8];

varying vec2 wpos;
varying vec2 ewpos;   // engine world x/z (wpos is the map's own coordinates), for distances to the camera
varying vec3 wnorm;
varying float wy;

// baked terrain detail (tools/bake_terrain.py, data/terrain/<land>.bake.pngb): R,G the normal's x,z from a 1024-px field with
// particle-hydraulic + thermal erosion on it (the mesh keeps the 257 grid, so the walk surface never moves), B silt laid
// where the water slowed, A where the water ran
uniform sampler2D bake_tex : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform float bake_on = 0.0;

float hash2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), s = f * f * (3.0 - 2.0 * f);
	float a = hash2(i), b = hash2(i + vec2(1, 0)), c = hash2(i + vec2(0, 1)), d = hash2(i + vec2(1, 1));
	return mix(mix(a, b, s.x), mix(c, d, s.x), s.y);
}

// Voxel Tools craters (scripts/world/craters.gd, computers only): compiled in only where craters.gd prepends
// #define WF_CRATERS (the land's ground: a round hole at each crater) or WF_VOXEL too (the voxel patch: drawn only inside
// its own craters' holes, UV from the world position) — web and phones never get the discard.
#ifdef WF_CRATERS
uniform vec4 craters[16];   // engine x, z, hole radius, 0
uniform int crater_n = 0;
uniform float crater_pad = 0.0;   // the voxel patch reaches this far past the ground's hole, so no crack shows between them
#endif
#ifdef WF_VOXEL
uniform vec2 vox_map_min = vec2(0.0);   // the map's engine-space corner (UV 0,0)
// the spheres this patch carved (engine x, y, z, radius): the land's baked normals and shade hold on the patch's untouched
// ground (so it matches the ground round the hole) and give way on the carved rock, which takes a cave's darker shade
uniform vec4 carves[32];
uniform int carve_n = 0;
#endif

void vertex() {
#ifdef WF_VOXEL
	UV = ((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - vox_map_min) / bounds.z;
#endif
	wpos = bounds.xy + UV * bounds.z;
	ewpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	wnorm = NORMAL;   // the ground mesh is unrotated: its normals are world normals
}

float sea_h(vec2 w) {
	float warp = vnoise(w * 0.11) * 9.0;
	return 0.11 * sin((w.x * 0.82 + w.y * 0.57) * 1.7 + warp) + 0.06 * sin((w.x * -0.4 + w.y * 0.9) * 0.9 + warp * 0.6)
		+ 0.18 * vnoise(w * 0.9) + 0.09 * vnoise(w * 2.7) + 0.05 * vnoise(w * 7.3);
}

// the layer's surface as a ratio to its own average: ~1 where the texture is average, darker in its cracks, lighter on its crests
vec3 dtl(int layer, vec2 w, float tile) {
	vec3 m = max(detail_mean[layer], vec3(0.05));
	vec3 a = texture(detail, vec3(w / tile, float(layer))).rgb / m;
	vec3 b = texture(detail, vec3(vec2(w.y, -w.x) / (tile * 2.9) + 0.37, float(layer))).rgb / m;
	vec3 r = clamp(a, 0.25, 2.4) * clamp(b, 0.25, 2.4);
	float l = dot(r, vec3(0.3, 0.5, 0.2));
	return mix(vec3(l), r, 0.4);
}

void fragment() {
#ifdef WF_CRATERS
	{
		bool in_hole = false;
		for (int k = 0; k < crater_n; k++) {
			if (distance(ewpos, craters[k].xy) < craters[k].z + crater_pad) { in_hole = true; }
		}
#ifdef WF_VOXEL
		if (!in_hole) { discard; }
#else
		if (in_hole) { discard; }
#endif
	}
#endif
	// dither the lookup by a texel so cover edges read as ragged ground, not pixels (the index itself must stay exact)
	// The stepped edges still showed from the ground (polish, Nov 21), so: warp the lookup at the texel's own scale, blend
	// the four nearest covers' colours, and keep the nearest one's index for the detail below.
	vec2 sz = vec2(textureSize(data_tex, 0));
	vec2 texel = 1.0 / sz;
	float tm = bounds.z * texel.x;   // metres per texel
	vec2 q = wpos / tm;
	vec2 j = vec2(vnoise(q * 0.7) + 0.5 * vnoise(q * 2.3 + 3.1), vnoise(q * 0.7 + 17.0) + 0.5 * vnoise(q * 2.3 + 9.7)) / 1.5 - 0.5;
	// and a slower wander on top, so a field's or a dirt yard's straight map edge comes out ragged (owner, Nov 28: "grass
	// and dirt don't look right" — a ploughed square sat on the meadow with ruler edges)
	j += (vec2(vnoise(q * 0.21 + 5.0), vnoise(q * 0.21 + 11.0)) - 0.5) * 1.3;
	vec2 px = (UV + j * texel * 1.8) * sz - 0.5;
	vec2 f = fract(px);
	vec2 b0 = (floor(px) + 0.5) * texel;
	int c00 = clamp(int(round(texture(data_tex, b0).r * 255.0)), 0, 31);
	int c10 = clamp(int(round(texture(data_tex, b0 + vec2(texel.x, 0.0)).r * 255.0)), 0, 31);
	int c01 = clamp(int(round(texture(data_tex, b0 + vec2(0.0, texel.y)).r * 255.0)), 0, 31);
	int c11 = clamp(int(round(texture(data_tex, b0 + texel).r * 255.0)), 0, 31);
	vec2 sf = smoothstep(0.25, 0.75, f);
	vec3 c = mix(mix(pal[c00], pal[c10], sf.x), mix(pal[c01], pal[c11], sf.x), sf.y);
	int cover = f.y < 0.5 ? (f.x < 0.5 ? c00 : c10) : (f.x < 0.5 ? c01 : c11);
	vec2 w = wpos;
	vec3 gn = normalize(wnorm);
	float silt = 0.0;
	float flowv = 0.0;
	float carve_w = 0.0;
#ifdef WF_VOXEL
	for (int k = 0; k < carve_n; k++) {
		float dd = distance(vec3(ewpos.x, wy, ewpos.y), carves[k].xyz);
		carve_w = max(carve_w, 1.0 - smoothstep(carves[k].w - 0.25, carves[k].w + 0.9, dd));
	}
#endif
	if (bake_on > 0.5) {
		vec4 bk = texture(bake_tex, UV);
		vec2 nxz = bk.rg * 2.0 - 1.0;
		gn = normalize(vec3(nxz.x, sqrt(max(1.0 - dot(nxz, nxz), 0.03)), nxz.y));
		gn = normalize(mix(gn, normalize(wnorm), carve_w));   // carved rock: its own shape
		// where the beaches reshaped the ground (shore_tex B) the bake's normals are of the old bank: the mesh's take over
		if (shore_on > 0.5) {
			float moved = texture(shore_tex, UV).b;
			gn = normalize(mix(gn, normalize(wnorm), clamp(moved * 1.5, 0.0, 1.0)));
		}
		NORMAL = normalize((VIEW_MATRIX * vec4(gn, 0.0)).xyz);
		silt = bk.b * (1.0 - carve_w);
		flowv = bk.a * (1.0 - carve_w);
	}
	// smooth grain (two octaves of value noise): the hashed 33 cm cells it replaced read as pixel squares up close
	// (Verdant Forest pass, Nov 18)
	float grain = vnoise(w * 2.3) * 0.6 + vnoise(w * 7.1 + 5.3) * 0.4 - 0.5;
	float rough = 0.92;
	float spec_wet = 0.0;   // the owner's shoreline shader: specular rises on the wet sand
	vec3 emit = vec3(0.0);
	if (cover == i_forest || cover == i_dense || cover == i_marsh) {
		float crown = vnoise(w * 0.8);
		c += vec3(0.7, 1.0, 0.5) * ((crown - 0.5) * 40.0 + grain * 10.0) / 255.0;
		c *= mix(0.74, 1.0, smoothstep(0.18, 0.42, crown));   // soft shade under the crowns, not hard-edged blots
		if (bog > 0.5) {
			// black tea water standing in pools between the roots (most of the marsh, a little of the drowned forest),
			// mirror-still, with mud and moss around them
			float pool = smoothstep(0.48, 0.6, vnoise(w * 0.045 + 7.0) * 0.65 + vnoise(w * 0.19) * 0.35 + (cover == i_marsh ? 0.12 : -0.08));
			c = mix(c * vec3(0.8, 0.85, 0.7), vec3(0.025, 0.04, 0.03), pool);
			rough = mix(0.95, 0.04, pool);
		}
	} else if (cover == i_meadow || cover == i_grass || cover == i_scrub) {
		// a sward, not a painted floor (Nov 28): broad greener and drier swathes, tufts at a stride's scale, the grain of
		// the blades, and thin bare earth showing between the tufts where it's driest (more of it in the scrub)
		float patchy = vnoise(w * 0.05) * 0.6 + vnoise(w * 0.016 + 3.0) * 0.4;
		float tufts = vnoise(w * 1.6) * 0.55 + vnoise(w * 4.1 + 7.0) * 0.3 + vnoise(w * 10.5) * 0.15;
		float streak = vnoise(vec2(w.x * 8.0, w.y * 2.0) + vnoise(w * 0.45) * 3.0);
		vec3 lush = c * vec3(0.84, 1.04, 0.8);
		vec3 dry = mix(c, vec3(0.6, 0.55, 0.36), 0.4);
		c = mix(lush, dry, smoothstep(0.35, 0.85, patchy) * (1.0 - 0.7 * lush_amt));
		c *= 0.8 + 0.32 * tufts + 0.12 * (streak - 0.5);
		float bare_g = smoothstep(0.66, 0.84, vnoise(w * 0.85 + 13.0) * 0.7 + patchy * 0.35 + (cover == i_scrub ? 0.18 : -0.08));
		c = mix(c, vec3(0.34, 0.27, 0.19) * (0.8 + 0.4 * tufts), bare_g * 0.5 * (1.0 - 0.8 * lush_amt));
		if (grass_near > 0.0) {
			// under the grass field's blades: the shaded sward among the roots — darker and still green (Jan 2: it was an
			// olive-grey that read as a bare beige dome round the camera between the blades)
			float under = 1.0 - smoothstep(grass_near * 0.65, grass_near * 1.05, length(ewpos - CAMERA_POSITION_WORLD.xz));
			c = mix(c, c * vec3(0.4, 0.52, 0.32) * (0.8 + 0.4 * tufts), under);
		}
		rough = 0.95;
	} else if (cover == i_crop) {
		// farmland: fields of their own (a hash per 55 m plot) — ripe grain, green rows, fresh ploughing or stubble —
		// with furrows running one way or the other across each, and the darker soil between the rows
		// (a plot's kind is a low-discrepancy sequence over its index, so region_3d.gd crop_plot() agrees on the CPU)
		vec2 plot = floor(w / 55.0);
		float ph = fract(plot.x * 0.56984029 + plot.y * 0.75487766 + 0.71);
		float kind = fract(plot.x * 0.75487766 + plot.y * 0.56984029 + 0.13);
		float u = ph > 0.5 ? w.x : w.y;
		float rows = 0.5 + 0.5 * sin(u * 6.2832 / 0.85);   // crests at u = (k + 0.25) * 0.85: where the grass field plants the rows
		float fine = vnoise(w * 6.0) * 0.6 + vnoise(w * 15.0) * 0.4;
		vec3 soil = vec3(0.29, 0.21, 0.14) * (0.85 + 0.3 * fine);
		vec3 crop;
		float cover_amt;
		if (kind < 0.4) {
			crop = c * (0.85 + 0.25 * fine);                         // ripe grain, the palette's gold (it turns with the season)
			cover_amt = 0.92;
		} else if (kind < 0.68) {
			crop = mix(c, vec3(0.3, 0.42, 0.16), 0.75) * (0.85 + 0.3 * fine);   // green rows
			cover_amt = 0.7;
		} else if (kind < 0.86) {
			crop = soil * 1.25;                                        // fresh ploughing: ridges and furrows
			cover_amt = 0.5;
		} else {
			crop = mix(c, soil, 0.45) * (0.8 + 0.4 * fine);           // stubble
			cover_amt = 0.8;
		}
		// the furrow shows between the rows but the field still reads as its crop from a stride away
		c = mix(mix(crop, soil, 0.65), crop, smoothstep(1.0 - cover_amt - 0.2, 1.0 - cover_amt + 0.35, rows));
		c *= 0.92 + 0.16 * vnoise(w * 0.07);
		rough = 0.96;
	} else if (cover == i_dirt) {
		// bare earth: clods, damp darker patches, scattered stones, and the grass creeping back in at the edges
		float clod = vnoise(w * 2.6) * 0.6 + vnoise(w * 7.0) * 0.4;
		float damp = smoothstep(0.45, 0.75, vnoise(w * 0.08 + 2.0));
		float stone = step(0.982, hash2(floor(w * 6.0)));
		c *= 0.8 + 0.32 * clod;
		c = mix(c, c * 0.62, damp * 0.6);
		c = mix(c, vec3(0.58, 0.56, 0.52) * (0.8 + 0.4 * clod), stone * 0.75);
		float creep = smoothstep(0.62, 0.86, vnoise(w * 0.33 + 9.0) * 0.8 + vnoise(w * 1.9) * 0.2);
		if (i_grass >= 0) {
			c = mix(c, pal[i_grass] * (0.75 + 0.35 * clod), creep * 0.6);
		}
		rough = 0.97;
	} else if (cover == i_desert || cover == i_dunes || cover == i_sandstone || cover == i_wash) {
		// the ripples and drifts are patterns laid across the flat; up a cliff they stretch into smooth vertical smears
		// (region-vs-reference pass, Jan 2: Solara's canyon walls read as poured taffy) — there the face takes sandstone
		// beds that follow the height instead, broken by a noise that runs across the face
		float cliff = smoothstep(0.18, 0.45, 1.0 - gn.y);
		float rip = sin(w.x * 0.5 + w.y * 0.3 + vnoise(w * 0.03) * 8.0);
		c += (vec3(8.0, 6.0, 4.0) * rip * (1.0 - cliff) + vec3(12.0, 10.0, 8.0) * grain) / 255.0;
		// wind-blown sand: broad lighter and darker drifts so the dunes read under a high sun
		c *= mix(0.88 + 0.22 * vnoise(w * 0.012 + vnoise(w * 0.004) * 2.0), 1.0, cliff);
		vec2 across = vec2(w.x + w.y, wy);
		float bed = wy * 0.9 + vnoise(across * 0.05) * 4.0;
		float beds = 0.78 + 0.12 * sin(bed) + 0.07 * sin(bed * 3.7 + 1.1) + 0.05 * (vnoise(across * vec2(0.6, 2.2)) - 0.5);
		float ledge = smoothstep(0.55, 0.9, vnoise(vec2(across.x * 0.08, wy * 0.45)));   // harder beds stand out paler
		vec3 face = c * beds * mix(1.0, 1.12, ledge) * (0.9 + 0.2 * vnoise(across * 0.7));
		c = mix(c, face, cliff);
	} else if (cover == i_lava || cover == i_magma) {
		// a lava flow: cooled crust plates drifting downstream, molten seams glowing between them, the seams breathing
		vec2 fl = w * 0.14 + vec2(TIME * 0.025, TIME * 0.04);
		float seam = 1.0 - abs(vnoise(fl + vnoise(w * 0.05) * 2.0) * 2.0 - 1.0);
		float v = 1.0 - abs(vnoise(w * 0.18 + TIME * 0.03) * 2.0 - 1.0);
		float breathe = 0.85 + 0.15 * sin(TIME * 1.3 + vnoise(w * 0.02) * 6.0);
		// magma (the crater, the pools) is mostly molten with crust rafts floating on it — it was solid white-hot and
		// blew out the whole crater (Nov 18, against the owner's volcano photo: dark rock, orange-red seams)
		// (Dec 6, the owner's picture 18, docs/reference/world-dec6: black crust with the glow only in its cracks — the
		// pools read as one orange sheet across the land; now crust with bright seams, a little heat everywhere)
		float hot = cover == i_magma ? mix(0.03, 0.9, smoothstep(0.93, 0.99, seam)) * breathe
			: max(smoothstep(0.94, 0.995, seam), smoothstep(0.96, 0.998, v)) * breathe;
		// (the seam is a ridge of the noise, 1 - |2n - 1|: from 0.8 up it was a third of the ground, wide orange bands down
		// the hillsides; from 0.94 it is the thin cracks of the picture)
		vec3 crust = vec3(0.07, 0.05, 0.05) * (0.8 + 0.4 * vnoise(fl * 3.0));
		c = mix(crust, vec3(0.95, 0.38, 0.1), hot);
		emit = mix(vec3(0.75, 0.12, 0.02), vec3(1.0, 0.34, 0.06), hot * hot) * hot * (cover == i_magma ? 1.5 : 2.2);
	} else if (cover == i_ash || cover == i_basalt) {
		// volcanic ground: cinder grain, darker cooled-flow plates with cracks between, a few embers still glowing
		float plate = vnoise(w * 0.09 + vnoise(w * 0.02) * 3.0);
		float crack = 1.0 - smoothstep(0.0, 0.05, abs(plate - 0.5));
		c *= 0.82 + 0.3 * vnoise(w * 0.35) + grain * 0.25;
		c = mix(c, c * 0.55, smoothstep(0.55, 0.75, plate) + crack * 0.6);
		rough = 0.95;
		float sp = hash2(floor(w * 1.7));
		emit = vec3(1.0, 0.3, 0.06) * step(0.9975, sp) * embers * (0.6 + 0.4 * sin(TIME * 2.0 + sp * 40.0))
			+ vec3(0.9, 0.2, 0.04) * crack * smoothstep(0.62, 0.8, vnoise(w * 0.013)) * embers * 0.5;
	} else if (cover == i_crystal) {
		// crystal fields are dark glassy rock with the glow in thin veins and scattered shards (the owner's "MOONLIGHT -
		// FRACTURE ZONE" photo; the old flat purple with bright speckle read as a painted floor)
		float vein = 1.0 - smoothstep(0.0, 0.035, abs(vnoise(w * 0.07 + vnoise(w * 0.02) * 2.5) - 0.5));
		float sp = vnoise(w * 1.3);
		c = vec3(0.07, 0.07, 0.13) * (0.8 + 0.5 * vnoise(w * 0.4));
		emit = mix(vec3(0.25, 0.75, 1.0), vec3(0.6, 0.3, 1.0), vnoise(w * 0.01)) * (vein * 1.6 + smoothstep(0.86, 0.97, sp) * 0.9);
		rough = 0.25;
	} else if (cover == i_rift) {
		float k = 1.0 - abs(vnoise(w * 0.25 + TIME * 0.05) * 2.0 - 1.0);
		emit = vec3(0.6, 0.2, 1.0) * k * 1.6;
	} else if (cover == i_urban || cover == i_paved || cover == i_town) {
		c += vec3(10.0) / 255.0 * grain;
		// paving slabs 4 m square with darker joints, and at night in the rain puddles in patches: glossy where the water
		// stands, matt between (a uniform mirror read as a blue sheet in Neon City's Street View — Nov 18)
		vec2 slab = fract(w / 4.0);
		float joint = 1.0 - step(0.035, min(min(slab.x, 1.0 - slab.x), min(slab.y, 1.0 - slab.y)));
		c *= 1.0 - joint * 0.14;
		c *= mix(0.95, 1.05, hash2(floor(w / 4.0)));
		// by day, worn warm stone rather than bright concrete (Riverdale's square blew out to white — Nov 18)
		c *= mix(vec3(0.78, 0.75, 0.7), vec3(1.0), wet);
		float puddle = smoothstep(0.5, 0.68, vnoise(w * 0.07 + 3.1) * 0.7 + vnoise(w * 0.31) * 0.3);
		rough = mix(0.85, mix(0.62, 0.06, puddle), wet);
		c *= mix(1.0, mix(0.62, 0.38, puddle), wet);
	} else if (cover == i_snow || cover == i_ice) {
		rough = 0.55;
		c += vec3(6.0) / 255.0 * grain;
		// snow does not hold on the steep faces: dark rock shows through there, in streaks down the fall line, and the
		// drifts between have soft wind ripples (the owner's Frostspire photos: white ridges, dark crags)
		float steep = 1.0 - gn.y;
		float streaks = vnoise(vec2(w.x * 0.15, w.y * 0.15) + vnoise(w * 0.03) * 4.0);
		float bare = smoothstep(0.22, 0.42, steep + (streaks - 0.5) * 0.25);
		// wind-carved relief (Jan 2, against the Frostspire / Frostveil boards: the snow was a flat white with no shape):
		// sastrugi ridges across the wind, softer drifts and fine crust, as a bump on the normal so they catch the low sun
		// and hold blue shade; the albedo off pure white so the shading reads; a few sparkling crystals
		vec2 qa = vec2(w.x * 0.8 + w.y * 0.6, -w.x * 0.6 + w.y * 0.8);
		float fade_n = 1.0 - smoothstep(60.0, 220.0, distance(ewpos, CAMERA_POSITION_WORLD.xz));
		vec2 eb = vec2(0.35, 0.0);
		float s0 = vnoise(vec2(qa.x * 0.9, qa.y * 0.22)) * 0.6 + vnoise(qa * 2.3) * 0.25 + vnoise(qa * 7.0) * 0.15;
		float sx = vnoise(vec2((qa.x + eb.x) * 0.9, qa.y * 0.22)) * 0.6 + vnoise((qa + eb.xy) * 2.3) * 0.25 + vnoise((qa + eb.xy) * 7.0) * 0.15;
		float sy = vnoise(vec2(qa.x * 0.9, (qa.y + eb.x) * 0.22)) * 0.6 + vnoise((qa + eb.yx) * 2.3) * 0.25 + vnoise((qa + eb.yx) * 7.0) * 0.15;
		vec2 dq = vec2(sx - s0, sy - s0) / eb.x * 0.55 * fade_n * (1.0 - bare);
		vec2 dw = vec2(dq.x * 0.8 - dq.y * 0.6, dq.x * 0.6 + dq.y * 0.8);   // back from the wind's frame to the map's
		vec3 gs = normalize(gn + vec3(-dw.x, 0.0, -dw.y));
		NORMAL = normalize((VIEW_MATRIX * vec4(gs, 0.0)).xyz);
		vec3 snow = min(c, vec3(0.86, 0.89, 0.93)) * (0.95 + 0.05 * s0);
		c = mix(snow * (0.96 + 0.04 * sin(w.x * 0.8 + vnoise(w * 0.05) * 6.0)), vec3(0.16, 0.16, 0.18) * (0.8 + 0.4 * streaks), bare);
		rough = mix(rough, 0.9, bare);
		emit += vec3(0.8, 0.9, 1.0) * step(0.9988, hash2(floor(w * 11.0))) * 0.9 * (1.0 - bare) * fade_n;
	} else {
		c += vec3(16.0, 15.0, 14.0) / 255.0 * grain;
	}
	if (bake_on > 0.5 && cover != i_lava && cover != i_magma && cover != i_crystal && cover != i_rift && cover != i_snow && cover != i_ice
			&& cover != i_urban && cover != i_paved && cover != i_town) {
		// the water's work: silt fans pale and sandy where it slowed, the channels it ran down a little damper and darker
		c = mix(c, c * vec3(1.14, 1.07, 0.9) + vec3(0.012), clamp(silt * 0.55, 0.0, 0.55));
		c *= 1.0 - flowv * 0.12;
		rough = mix(rough, rough * 0.9, flowv * 0.5);
	}
	if (sea > 0.5) {
		// micro-relief: the ripples, grain and pits bend the normal so the light picks the floor out in detail
		vec2 e = vec2(0.35, 0.0);
		float h0 = sea_h(w);
		vec2 g = vec2(sea_h(w + e.xy) - h0, sea_h(w + e.yx) - h0) / 0.35;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(-g.x, 0.0, -g.y, 0.0)).xyz * 0.9);
		float steep = 1.0 - gn.y;
		float warp = vnoise(w * 0.11) * 9.0;
		float rip = sin((w.x * 0.82 + w.y * 0.57) * 1.7 + warp);
		float rip2 = sin((w.x * -0.4 + w.y * 0.9) * 0.9 + warp * 0.6);
		c *= 1.0 + 0.11 * rip + 0.06 * rip2;
		// (Dec 6, the owner's cove picture: under clear water the floor near the beach is clean pale sand — the darker
		// silt and weed patches only come in with depth, soft-edged, and the pebbles are fewer there)
		float below = water_y - wy;
		float deepish = smoothstep(1.2, 6.0, below);
		float silt = smoothstep(0.5, 0.8, vnoise(w * 0.05 + 5.0) * 0.65 + vnoise(w * 0.23) * 0.35);
		c = mix(c, c * vec3(0.62, 0.7, 0.72), silt * mix(0.12, 0.55, deepish));
		float shell = step(0.988, hash2(floor(w * 5.0))) * (1.0 - smoothstep(0.12, 0.3, length(fract(w * 5.0) - 0.5)));
		c += vec3(0.5, 0.45, 0.4) * shell * 0.5;
		float pebble = step(0.97, hash2(floor(w * 2.2 + 17.0))) * (1.0 - smoothstep(0.18, 0.4, length(fract(w * 2.2 + 17.0) - 0.5)));
		c = mix(c, vec3(0.22, 0.26, 0.3), pebble * mix(0.25, 0.7, deepish));
		// steep faces are bare rock with strata that follow the contours
		float strata = 0.5 + 0.5 * sin(w.x * 0.3 + w.y * 0.22 + vnoise(w * 0.4) * 5.0) ;
		float rock = smoothstep(0.16, 0.34, steep);
		c = mix(c, vec3(0.16, 0.22, 0.27) * (0.65 + 0.6 * strata) * (0.8 + 0.4 * vnoise(w * 0.9)), rock);
		rough = mix(0.75, 0.95, rock);
		// caustics: the sun's net of light drifting over the floor
		float k1 = 1.0 - abs(vnoise(w * 0.33 + vec2(TIME * 0.17, -TIME * 0.11)) * 2.0 - 1.0);
		float k2 = 1.0 - abs(vnoise(w * 0.47 + vec2(-TIME * 0.13, TIME * 0.19) + 7.0) * 2.0 - 1.0);
		float caus = pow(k1 * k2, 6.0) * 1.6;
		c += vec3(0.35, 0.7, 0.75) * caus * (1.0 - rock) * 0.35;   // the water draws the sharp caustics now (water3d)
	}
	// under a coast's water: the owner's beach_shoreline_terrain.gdshader (Dec 6) — his seabed albedo below the swash,
	// blending up into the dry sand (the map's own sea colours stay only far out)
	if (shore_on > 0.5 && sea < 0.5 && wy < water_y) {
		float swash_u = sin(TIME * wash_speed + w.x * 0.12 + w.y * 0.09) * wash_amplitude;
		float h_u = wy - (water_y + swash_u);
		vec3 bed = mix(seabed_albedo, sand_col, smoothstep(-1.2, 0.4, h_u)) / max(tint, vec3(0.3));
		c = mix(bed, c, smoothstep(6.0, 20.0, water_y - wy));
		rough = 0.12;
	}
	// the beach: powder sand over whatever the map painted, rippled by the wind, darker and glossy where the swash runs up
	// and drains back (it moves), the sea bed sand under the shallows
	float sand = 0.0;
	if (shore_on > 0.5 && sea < 0.5 && cover != i_urban && cover != i_paved && cover != i_town && cover != i_lava
			&& cover != i_magma && cover != i_snow && cover != i_ice && cover != i_crystal && cover != i_rift) {
		float sm = texture(shore_tex, UV).r;
		float edge = vnoise(w * 0.07) * 0.6 + vnoise(w * 0.33) * 0.4;
		sand = smoothstep(0.28, 0.62, sm + (edge - 0.5) * 0.45);
		sand *= 1.0 - smoothstep(0.3, 0.5, 1.0 - normalize(wnorm).y);     // the faces of a headland stay rock
	}
	// the coast's steep faces: sandstone bluffs with strata, not grass on a wall (shore_tex G: near the sea)
	if (shore_on > 0.5 && sea < 0.5) {
		float bl = texture(shore_tex, UV).g;
		float st = smoothstep(0.32, 0.55, 1.0 - normalize(wnorm).y) * bl;
		if (st > 0.0) {
			float strata = 0.5 + 0.5 * sin(wy * 2.1 + vnoise(w * 0.12) * 3.0);
			vec3 rockc = mix(sand_col * vec3(0.72, 0.64, 0.55), vec3(0.42, 0.38, 0.34), 0.35) / max(tint, vec3(0.3));
			c = mix(c, rockc * (0.78 + 0.3 * strata) * (0.85 + 0.3 * vnoise(w * 0.9)), st);
			rough = mix(rough, 0.93, st);
		}
	}
	if (sand > 0.0) {
		float ripple = sin(w.x * 1.4 + w.y * 0.8 + vnoise(w * 0.18) * 5.0);
		float fine = vnoise(w * 9.0) * 0.5 + vnoise(w * 23.0) * 0.5;
		float drift = vnoise(w * 0.035);
		// the land's tint keeps its brightness on the sand but not its hue: the isles' warm tint (their Nov 18 fix against
		// the white blow-out) still dims it; a green land's tint no longer turns the sand green
		vec3 tn = max(tint, vec3(0.3));
		vec3 sc = sand_col * (dot(tn, vec3(0.3, 0.59, 0.11)) / tn) * (0.94 + 0.035 * ripple + 0.1 * (fine - 0.5) + 0.08 * (drift - 0.5));
		float shell = step(0.993, hash2(floor(w * 4.0))) * (1.0 - smoothstep(0.1, 0.3, length(fract(w * 4.0) - 0.5)));
		sc = mix(sc, vec3(0.97, 0.94, 0.9), shell * 0.6);
		float rel = wy - water_y;
		// the owner's beach_shoreline_terrain.gdshader (Dec 6), his bands as written: the swash pulses up the slope; wet
		// from under the water to wet_band_height above it; the wet sand darkened by his tint ×1.45; glossy wet
		// (roughness 0.12) to matte dry (0.88), specular up where it is wet
		float swash = sin(TIME * wash_speed + w.x * 0.12 + w.y * 0.09) * wash_amplitude;
		float h_above_water = wy - (water_y + swash);
		float wetv = 1.0 - smoothstep(-0.15, wet_band_height, h_above_water);
		vec3 base_sand = mix(seabed_albedo / max(tint, vec3(0.3)), sc, smoothstep(-1.2, 0.4, h_above_water));
		sc = mix(base_sand, base_sand * wet_sand_tint * 1.45, wetv);
		float damp = 0.0;
		spec_wet = wetv;
		// caustics on the sand under the clear shallows (the owner's ocean pictures): the sun's light network, moving
		if (rel < 0.0) {
			float ca = vnoise(w * 0.85 + vec2(TIME * 0.35, TIME * 0.2));
			float cb = vnoise(w * 1.1 - vec2(TIME * 0.27, -TIME * 0.31) + 3.7);
			float caust = pow(1.0 - abs(ca - cb) * 2.0, 6.0);
			sc += vec3(0.55, 0.62, 0.6) * caust * (1.0 - smoothstep(0.0, 4.5, -rel)) * 0.6;
		}
		c = mix(c, sc, sand);
		rough = mix(rough, mix(0.88, 0.12, wetv), sand);   // the owner's Dec 6 shoreline shader: glossy wet, matte dry
	}
	if (detail_on > 0.0 && sea < 0.5) {
		int layer = 4;
		float k = 0.8;
		float tile = 5.0;
		if (cover == i_forest || cover == i_dense) { layer = 0; k = 0.9; }
		else if (cover == i_marsh) { layer = 1; k = 0.9; }
		else if (cover == i_meadow || cover == i_grass || cover == i_scrub) { layer = 1; k = 0.55; tile = 6.0; }
		else if (cover == i_crop) { layer = 1; k = 0.5; tile = 6.0; }
		else if (cover == i_dirt) { layer = 4; k = 0.9; }
		else if (cover == i_desert || cover == i_dunes || cover == i_sandstone || cover == i_wash) { layer = 2; k = 0.9; tile = 6.0; }
		else if (cover == i_ash || cover == i_basalt) { layer = 3; k = 0.85; }
		else if (cover == i_urban || cover == i_paved || cover == i_town) { layer = 5; k = 0.7; tile = 4.0; }
		else if (cover == i_lava || cover == i_magma || cover == i_crystal || cover == i_rift || cover == i_snow || cover == i_ice) { k = 0.0; }
		if (sand > 0.5) { layer = 2; k = 0.45; tile = 5.0; }
		vec3 d = dtl(layer, w, tile);
		c *= mix(vec3(1.0), d, k * detail_on);
		// steep ground is bare rock, whatever grows on the flats (snow keeps its own)
		float steep_r = 1.0 - gn.y;
		// rock on a cliff is mapped from three sides (triplanar), so it stops smearing down the faces
		vec3 rk = dtl(6, w, 7.0);
		if (steep_r > 0.1) {
			vec3 tw = pow(abs(gn), vec3(4.0));
			tw /= tw.x + tw.y + tw.z;
			rk = rk * tw.y + dtl(6, vec2(w.y, wy), 7.0) * tw.x + dtl(6, vec2(w.x, wy), 7.0) * tw.z;
		}
		// height blend (the Destiny / Unreal way): the weight is pushed by each layer's own relief, so rock shows first through
		// the ground's low spots and soil lingers in the rock's cracks - a ragged, believable seam, not a straight fade
		float h_rock = dot(rk, vec3(0.333));
		float h_gnd = dot(d, vec3(0.333));
		float base_w = smoothstep(0.14, 0.5, steep_r + (vnoise(w * 0.35) - 0.5) * 0.12);
		float rock_w = smoothstep(0.35, 0.65, base_w + (h_rock - h_gnd) * 0.9 * base_w * (1.0 - base_w) * 4.0)
			* (cover == i_snow || cover == i_ice ? 0.0 : 0.85);
		vec3 seam = c * rk * 0.95;
		seam *= mix(1.0, 0.72, smoothstep(0.0, 0.5, rock_w) * (1.0 - smoothstep(0.5, 0.9, rock_w)));   // dark soil in the seam
		c = mix(c, seam, rock_w * detail_on);
	}
	float occ = mix(1.0, texture(occ_tex, (wpos - bounds.xy) / bounds.z).r, occ_amt);
#ifdef WF_VOXEL
	// the carved rock: the land's shade map is of the ground before the blast; the blast's walls take a cave's shade, the
	// same wherever it opened them (the map has no record of how deep the rock over a cave runs)
	occ = mix(occ, 0.55, carve_w);
#endif
#ifdef WF_CRATERS
	// the blast's scorch, fading out past the hole onto the ground (the same on both sides of the seam)
	for (int k = 0; k < crater_n; k++) {
		float sd = distance(ewpos, craters[k].xy) / max(craters[k].z, 0.5);
		float sc = (1.0 - smoothstep(0.5, 1.35, sd + (vnoise(ewpos * 0.9) - 0.5) * 0.35)) * 0.8;
		c *= mix(1.0, 0.38, sc);
		rough = mix(rough, 0.95, sc);
	}
#endif
	// volcanic ground reads as dark rock, not coal (owner, Jan 2, lighting to the boards): the palette's basalt, the cooled
	// plates and the detail layer together left it at ~4% - black in any shade, where the Ember Peaks board's rock is a
	// readable grey-brown lit warm by the fire
	if (cover == i_ash || cover == i_basalt) {
		c = c * 2.0 + vec3(0.03, 0.024, 0.02);
	}
	// the map's grid points sit at i / (n - 1); a texel's centre at (i + 0.5) / n
	vec2 suv = (wpos - bounds.xy) / bounds.z;
	sun_vis = sun_on > 0.5 ? texture(sun_tex, (suv * (sun_n - 1.0) + 0.5) / sun_n).r : 1.0;
	ALBEDO = clamp(c * tint * mix(0.55, 1.0, occ), 0.0, 1.0);
	AO = occ;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = rough;
	SPECULAR = mix(0.5, 0.78, spec_wet);
	spec_v = SPECULAR;
	EMISSION = emit + ALBEDO * fill_light * AO;
}

// the engine's own light, with the sun held back where the land shades itself (sun_vis); lamps and fire unchanged.
// Lambert diffuse and a GGX highlight, as the default ground looked (rough, with the wet and ice sheen of SPECULAR)
void light() {
	float att = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun_vis : 1.0);
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += ndl * att * LIGHT_COLOR / PI;
	vec3 hv = normalize(VIEW + LIGHT);
	float ndh = clamp(dot(NORMAL, hv), 0.0, 1.0);
	float a = max(ROUGHNESS * ROUGHNESS, 0.02);
	float a2 = a * a;
	float dd = ndh * ndh * (a2 - 1.0) + 1.0;
	float ggx = a2 / (PI * dd * dd);
	float f0 = 0.08 * spec_v * SPECULAR_AMOUNT;
	float fr = f0 + (1.0 - f0) * pow(1.0 - clamp(dot(VIEW, hv), 0.0, 1.0), 5.0);
	SPECULAR_LIGHT += ggx * fr * 0.25 * ndl * att * LIGHT_COLOR;
}
