// The phone look (owner, Dec 1: "I need better graphics for this game"): the Mobile and web renderers have no SSAO, so
// the street read flat — cars hovered over the road, walls met the pavement with no shade in the corner. One full-screen
// pass (vfx/look_post.gd) puts back what they lack, cheaply:
//   ambient occlusion from the depth buffer alone — the surface's normal from the depth's own slopes, eight taps in the
//     hemisphere over it (rotated per pixel), each asking whether something stands in front of that point: under a
//     car, where a wall meets the ground, between props. A tap far off in depth (a car in front of a far wall) counts
//     for nothing, so there are no halos.
//   a grade — cool shadows, warm highlights (the scene's own tints), a little S-curve and a vignette.
// `ao` 0 turns the occlusion off (Forward+, which has the real SSAO); `taps` 4 / 6 pairs by graphics tier.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, skip_vertex_transform, fog_disabled;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform float ao : hint_range(0.0, 2.0) = 1.0;
uniform float ao_radius = 0.9;           // metres
uniform float ao_range = 1.6;            // a tap this far off in depth is not this surface's neighbour
uniform int taps = 6;                    // 6 high, 4 medium (+2 taps each)
uniform vec3 shadow_tint : source_color = vec3(0.92, 0.96, 1.06);
uniform vec3 light_tint : source_color = vec3(1.05, 1.0, 0.93);
uniform float contrast = 1.06;
uniform float vignette = 0.22;
uniform float far_cut = 220.0;           // no occlusion on the skyline
uniform bool debug_ao = false;           // shots: the occlusion alone, white = open

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

vec3 view_pos(vec2 uv, mat4 inv) {
	float d = texture(depth, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, d);
#endif
	vec4 v = inv * vec4(ndc, 1.0);
	return v.xyz / v.w;
}

vec2 to_uv(vec3 p, mat4 proj) {
	vec4 c = proj * vec4(p, 1.0);
	return c.xy / c.w * 0.5 + 0.5;
}

// eight directions in a hemisphere about +z, longer ones fewer (more taps near the surface)
const vec3 KERNEL[8] = vec3[8](
	vec3(0.42, 0.10, 0.30), vec3(-0.30, 0.38, 0.22), vec3(-0.16, -0.48, 0.42), vec3(0.55, -0.42, 0.18),
	vec3(0.05, 0.72, 0.40), vec3(-0.78, -0.10, 0.36), vec3(0.62, 0.55, 0.52), vec3(-0.40, -0.70, 0.62));

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = textureLod(screen, uv, 0.0).rgb;
	float occ = 0.0;
	if (ao > 0.001) {
		vec3 p = view_pos(uv, INV_PROJECTION_MATRIX);
		float z0 = -p.z;
		if (z0 < far_cut) {
			// the surface's normal from the depth buffer's own slopes
			vec3 n = normalize(cross(dFdx(p), dFdy(p)));
			if (dot(n, p) > 0.0) {
				n = -n;
			}
			// a rotation per pixel (interleaved gradient noise) so eight taps don't band
			float a = 6.2831853 * fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
			vec3 r = vec3(cos(a), sin(a), 0.0);
			vec3 t = normalize(r - n * dot(r, n));
			vec3 b = cross(n, t);
			float sum = 0.0;
			int count = taps + 2;     // 6 or 8
			for (int i = 0; i < 8; i++) {
				if (i >= count) {
					break;
				}
				vec3 k = KERNEL[i];
				vec3 sp = p + (t * k.x + b * k.y + n * k.z) * ao_radius;
				vec2 suv = to_uv(sp, PROJECTION_MATRIX);
				if (suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0) {
					continue;
				}
				float scene = -view_pos(suv, INV_PROJECTION_MATRIX).z;
				float behind = -sp.z - scene;          // > 0: something stands in front of the sample point
				float near = 1.0 - smoothstep(ao_range * 0.5, ao_range, abs(z0 - scene));
				sum += smoothstep(0.03, 0.35, behind) * near;     // graded, not on/off: on/off read as grain
			}
			occ = sum / float(count) * (1.0 - smoothstep(far_cut * 0.6, far_cut, z0));
		}
	}
	vec3 col = c * (1.0 - clamp(occ * ao * 0.75, 0.0, 0.75));
	// the grade: split tint by luminance, a gentle S around mid grey, the vignette
	float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col *= mix(shadow_tint, light_tint, smoothstep(0.08, 0.7, l));
	col = mix(col, col * col * (3.0 - 2.0 * clamp(col, 0.0, 1.0)), clamp(contrast - 1.0, 0.0, 1.0) * step(col, vec3(1.0)));
	vec2 v = uv - 0.5;
	col *= 1.0 - vignette * smoothstep(0.25, 0.75, length(v * vec2(1.0, 0.8)) * 1.2);
	ALBEDO = debug_ao ? vec3(1.0 - clamp(occ * ao * 0.75, 0.0, 1.0)) * 1.2 : col;
}
