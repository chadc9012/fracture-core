shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// UNREAL-STYLE VERTEX-PAINTED LAYERING for streets, sidewalks and courtyard slabs (owner's Dec 29 steps).
// Paint vertex colour: RED = dirt build-up (kerbs, corners), GREEN = puddles (low spots). Black = clean base surface.
// The mesh needs vertex spacing of ~0.5-1.5 m or one quad blends across the whole block.
// Textures are optional: with none set, flat colours stand in and the blend, wetness and puddle logic still work.
// Packed ORM (R = occlusion, G = roughness, B = metallic), set sRGB off / VRAM compressed in the Import dock.
// global `wetness` (0..1, Project Settings > Shader Globals) darkens the porous base and widens the puddles in a rainstorm.
global uniform float wetness;

group_uniforms base_layer;
uniform vec4 base_tint : source_color = vec4(0.46, 0.46, 0.47, 1.0);
uniform sampler2D base_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D base_orm : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D base_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D base_height : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float base_uv_scale = 0.25;
uniform float base_roughness = 0.82;

group_uniforms dirt_layer;
uniform vec4 dirt_tint : source_color = vec4(0.19, 0.16, 0.12, 1.0);
uniform sampler2D dirt_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D dirt_orm : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_height : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float dirt_uv_scale = 0.35;
uniform float dirt_roughness = 0.95;

group_uniforms blending;
uniform float blend_sharpness : hint_range(0.02, 1.0) = 0.18;   // small = a hard, jagged height edge; large = a soft fade
uniform float puddle_depth : hint_range(0.0, 1.0) = 0.55;       // how far the puddle floods the surface (the height it hides)
uniform float puddle_roughness_max : hint_range(0.0, 0.5) = 0.25;
uniform float normal_strength : hint_range(0.0, 2.0) = 1.0;
uniform float wet_darkening : hint_range(0.0, 1.0) = 0.45;

varying vec3 world_pos;
varying vec4 paint;

// world-space UVs on the ground plane: no unique UVs needed, and slabs line up across meshes
vec2 ground_uv(float scale) {
	return world_pos.xz * scale;
}

// height-based blend: the layer with the higher (height + mask) wins, with a soft edge of `blend_sharpness`
float height_blend(float h_a, float h_b, float mask) {
	float a = h_a;
	float b = h_b + mask * 2.0 - 1.0;
	float m = max(a, b) - blend_sharpness;
	return clamp((b - m) / (max(a, b) - m + 0.0001), 0.0, 1.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	paint = COLOR;
}

void fragment() {
	vec2 buv = ground_uv(base_uv_scale);
	vec2 duv = ground_uv(dirt_uv_scale);
	float dirt_mask = clamp(paint.r, 0.0, 1.0);
	float puddle_mask = clamp(paint.g, 0.0, 1.0);

	vec3 b_alb = texture(base_albedo, buv).rgb * base_tint.rgb;
	vec3 d_alb = texture(dirt_albedo, duv).rgb * dirt_tint.rgb;
	vec3 b_orm = texture(base_orm, buv).rgb;
	vec3 d_orm = texture(dirt_orm, duv).rgb;
	vec3 b_nrm = texture(base_normal, buv).rgb;
	vec3 d_nrm = texture(dirt_normal, duv).rgb;
	float b_h = texture(base_height, buv).r;
	float d_h = texture(dirt_height, duv).r;

	// dirt over base, decided by height so it collects in the cracks and clings to the edges
	float dirt_w = height_blend(b_h, d_h, dirt_mask) * smoothstep(0.0, 0.08, dirt_mask);
	vec3 albedo = mix(b_alb, d_alb, dirt_w);
	vec3 normal_map = mix(b_nrm, d_nrm, dirt_w);
	float ao = mix(b_orm.r, d_orm.r, dirt_w);
	float rough_tex = mix(b_orm.g, d_orm.g, dirt_w);
	float rough = mix(base_roughness, dirt_roughness, dirt_w) * mix(0.55, 1.0, rough_tex);   // never flat: the texture drives it
	float metal = mix(b_orm.b, d_orm.b, dirt_w) * 0.0;                                       // ground is dielectric

	// wet: porous base darkens with the global wetness, and puddles fill the low spots (height decides the jagged edge)
	float surface_h = mix(b_h, d_h, dirt_w);
	float puddle = clamp(puddle_mask + wetness * 0.35, 0.0, 1.0);
	float flood = smoothstep(0.0, blend_sharpness, puddle * (1.0 + puddle_depth) - surface_h * puddle_depth);
	float puddle_w = clamp(flood * step(0.001, puddle), 0.0, 1.0);
	float wet = clamp(wetness * (1.0 - dirt_w * 0.5), 0.0, 1.0);
	albedo *= mix(1.0, 1.0 - wet_darkening, max(wet, puddle_w));
	rough = mix(rough, min(rough, puddle_roughness_max), max(puddle_w, wet * 0.6));
	// a puddle's surface is flat: the ground's normal detail is damped in it
	vec3 flat_n = vec3(0.5, 0.5, 1.0);
	normal_map = mix(normal_map, flat_n, puddle_w * 0.85);

	ALBEDO = albedo;
	NORMAL_MAP = normal_map;
	NORMAL_MAP_DEPTH = normal_strength;
	AO = ao;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = clamp(rough, 0.02, 1.0);
	METALLIC = metal;
	SPECULAR = mix(0.5, 0.9, puddle_w);
}
