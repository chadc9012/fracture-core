// The cinematic pass (owner, Dec 25: "Volumetric light, Lens flare, Heat haze, Motion blur, Depth of field"): one
// full-screen pass after the opaque frame (scripts/vfx/cinema_post.gd sets it every frame), for every renderer:
//   heat haze      the far ground shimmers — the picture's own pixels nudged by rising noise, only past haze_from metres
//                  and in the lower part of the view (the hot ground), strength by the land and the hour
//   motion blur    a fast camera turn or a fast drive smears the frame along the camera's own screen-space motion
//   depth of field the far distance goes soft (a gentle lens, not a tilt-shift): the screen's mip blur past dof_from
//   volumetric light  sun shafts: the sky's bright pixels near the sun streak out radially from it (god rays through
//                  trees, past buildings), only while the sun is in the picture and not hidden
//   lens flare     a ghost chain through the screen's centre, a halo and a streak when the sun is in view
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, skip_vertex_transform, fog_disabled;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform vec2 sun_uv = vec2(0.5, 0.2);
uniform float sun_vis = 0.0;            // 0 hidden / off screen … 1 clear in view
uniform vec3 sun_col : source_color = vec3(1.0, 0.9, 0.75);
uniform float shafts = 0.0;
uniform float flare = 0.0;
uniform float haze = 0.0;
uniform float haze_from = 40.0;
uniform vec2 motion = vec2(0.0);        // the camera's screen-space motion this frame (uv units)
uniform float mblur = 0.0;
uniform float dof_from = 140.0;
uniform float dof = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.103)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// the sky (nothing drawn): depth 1 in the compatibility renderer, 0 under the others' reverse-z
float is_sky(vec2 p) {
	float d = texture(depth, p).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return step(0.99999, d);
#else
	return step(d, 0.00001);
#endif
}

float lin_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, d);
#endif
	vec4 v = inv_proj * vec4(ndc, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float z = lin_depth(uv, INV_PROJECTION_MATRIX);
	// heat haze: rising shimmer over the far ground
	if (haze > 0.0) {
		float far = smoothstep(haze_from, haze_from * 2.5, z) * (1.0 - smoothstep(1500.0, 4000.0, z));
		float low = smoothstep(0.25, 0.65, uv.y);     // the ground half of the frame
		float n = vnoise(vec2(uv.x * 60.0, uv.y * 30.0 + TIME * 3.0)) - 0.5;
		float n2 = vnoise(vec2(uv.x * 140.0 + 7.0, uv.y * 90.0 + TIME * 5.0)) - 0.5;
		uv += vec2(n * 0.6 + n2 * 0.4, n2 * 0.8) * 0.004 * haze * far * low;
	}
	vec3 c = textureLod(screen, uv, 0.0).rgb;
	// motion blur along the camera's motion
	// the player and anything close travel with the camera: they stay sharp, and their pixels are never smeared into the
	// background behind them (a near sample is skipped)
	if (mblur > 0.0 && length(motion) > 0.0008 && z > 6.0) {
		vec2 mstep = motion * mblur / 6.0 * smoothstep(8.0, 30.0, z);
		vec3 acc = c;
		float wsum = 1.0;
		for (int i = 1; i < 6; i++) {
			vec2 q = uv - mstep * float(i);
			float keep = step(6.0, lin_depth(q, INV_PROJECTION_MATRIX));
			acc += textureLod(screen, q, 0.0).rgb * keep;
			wsum += keep;
		}
		c = acc / wsum;
	}
	// depth of field: the far distance softens
	if (dof > 0.0) {
		float k = smoothstep(dof_from, dof_from * 3.0, z) * dof;
		c = mix(c, textureLod(screen, uv, 2.5).rgb, k);
	}
	// sun shafts: radial streaks of the bright sky toward the sun
	if (shafts > 0.0 && sun_vis > 0.0) {
		vec2 dir = (sun_uv - uv);
		float dist = length(dir);
		vec3 rays = vec3(0.0);
		float decay = 1.0;
		vec2 p = uv;
		vec2 stp = dir / 20.0;
		for (int i = 0; i < 20; i++) {
			p += stp;
			if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) break;
			float sky = is_sky(p);
			vec3 s = textureLod(screen, p, 1.0).rgb;
			float bright = max(dot(s, vec3(0.3, 0.59, 0.11)) - 0.55, 0.0);
			rays += s * bright * sky * decay;
			decay *= 0.93;
		}
		c += rays / 20.0 * sun_col * shafts * sun_vis * (1.0 - smoothstep(0.0, 0.9, dist)) * 2.5;
	}
	// lens flare: a halo and ghosts on the line through the centre
	if (flare > 0.0 && sun_vis > 0.0) {
		float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
		vec2 d = (uv - sun_uv) * vec2(aspect, 1.0);
		vec3 f = vec3(0.0);
		f += sun_col * pow(max(0.0, 1.0 - length(d) * 3.5), 3.0) * 0.5;                       // the glow
		f += sun_col * max(0.0, 1.0 - abs(d.y) * 90.0) * max(0.0, 1.0 - abs(d.x) * 1.2) * 0.25;  // the streak
		vec2 axis = vec2(0.5) - sun_uv;
		float gk[4] = float[](0.45, 0.8, 1.25, 1.7);
		vec3 gc[4] = vec3[](vec3(0.5, 0.7, 1.0), vec3(1.0, 0.6, 0.4), vec3(0.5, 1.0, 0.7), vec3(0.8, 0.6, 1.0));
		float gr[4] = float[](0.035, 0.06, 0.025, 0.09);
		for (int i = 0; i < 4; i++) {
			vec2 g = (uv - (sun_uv + axis * gk[i])) * vec2(aspect, 1.0);
			float r = length(g);
			f += gc[i] * (smoothstep(gr[i], gr[i] * 0.6, r) * 0.12 + smoothstep(gr[i] * 1.1, gr[i], r) * smoothstep(gr[i] * 0.85, gr[i], r) * 0.12);
		}
		c += f * flare * sun_vis * is_sky(clamp(sun_uv, vec2(0.001), vec2(0.999)));    // gone when the sun is behind something
	}
	ALBEDO = c;
}
