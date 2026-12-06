shader_type spatial;
// The planet on a cube-sphere (scripts/world/cube_sphere.gd): the painting sampled by direction from a cube map baked by
// tools/planet/bake_cubemap.py, so no texel is squeezed at the poles. Lit and tinted exactly like planet.gdshader.
render_mode unshaded, cull_back;

uniform samplerCube albedo_cube : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(-0.45, 0.35, -0.82);
uniform float night = 0.42;

varying vec3 world_n;
varying vec3 obj_dir;

void vertex() {
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	obj_dir = VERTEX;
}

void fragment() {
	vec3 c = texture(albedo_cube, normalize(obj_dir)).rgb;
	float lit = clamp(dot(normalize(world_n), normalize(sun_dir)) * 0.9 + 0.55, 0.0, 1.0);
	c *= mix(1.0 - night, 1.08, lit);
	ALBEDO = c;
}
