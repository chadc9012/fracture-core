// The street look (owner, Nov 29: black market and racing "Jetset radio style"): a full-screen pass that turns the lit
// scene into flat colour bands with black ink lines where the depth breaks — a cel-shaded, comic-book read of the same
// world. Drawn on a quad that covers the screen (vfx/cel_post.gd); `amount` fades it in and out.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, skip_vertex_transform, fog_disabled;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform float bands = 5.0;            // how many value steps
uniform float saturation = 1.35;
uniform float ink_px = 1.4;           // outline width in pixels
uniform float ink_depth = 0.035;      // relative depth jump that makes a line
uniform vec3 ink : source_color = vec3(0.03, 0.02, 0.05);

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float lin(vec2 uv, mat4 inv) {
	float d = texture(depth, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, d);
#endif
	vec4 v = inv * vec4(ndc, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = textureLod(screen, uv, 0.0).rgb;
	// flat bands: keep the hue, step the value, push the colour
	float l = max(max(c.r, c.g), c.b);
	// soft-edged steps: hard ones turn wet, reflective ground into speckle where the value sits on a band's edge
	float f = l * bands;
	float stepped = (floor(f) + smoothstep(0.3, 0.7, fract(f))) / bands;
	vec3 hue = c / max(l, 1e-4);
	vec3 cel = hue * mix(stepped, l, 0.3);
	float grey = dot(cel, vec3(0.299, 0.587, 0.114));
	cel = mix(vec3(grey), cel, saturation);
	// ink: a depth break against any of the four neighbours
	vec2 px = ink_px / VIEWPORT_SIZE;
	float d0 = lin(uv, INV_PROJECTION_MATRIX);
	float dn = max(max(abs(lin(uv + vec2(px.x, 0.0), INV_PROJECTION_MATRIX) - d0), abs(lin(uv - vec2(px.x, 0.0), INV_PROJECTION_MATRIX) - d0)),
		max(abs(lin(uv + vec2(0.0, px.y), INV_PROJECTION_MATRIX) - d0), abs(lin(uv - vec2(0.0, px.y), INV_PROJECTION_MATRIX) - d0)));
	float edge = smoothstep(ink_depth, ink_depth * 2.0, dn / max(d0, 0.5));
	edge *= 1.0 - smoothstep(120.0, 260.0, d0);      // no ink on the far skyline
	vec3 outc = mix(cel, ink, edge * 0.9);
	ALBEDO = mix(c, outc, amount);
}
