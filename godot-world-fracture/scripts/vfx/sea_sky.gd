extends RefCounted
## The water above and below Thalassia (owner, Nov 29: "the ocean looks low budget"): in place of one flat colour the
## background is a depth gradient — bright turquoise overhead with the surface's shimmering ceiling, a teal horizon the fog
## fades into, deep navy under the seabed — so distance and depth read the way they do in the open ocean.

const SHADER := """
shader_type sky;
uniform vec3 top : source_color = vec3(0.32, 0.82, 0.9);
uniform vec3 hor : source_color = vec3(0.03, 0.33, 0.47);
uniform vec3 deep : source_color = vec3(0.005, 0.06, 0.13);
void sky() {
	float y = EYEDIR.y;
	vec3 c = y > 0.0 ? mix(hor, top, pow(clamp(y, 0.0, 1.0), 0.55)) : mix(hor, deep, pow(clamp(-y, 0.0, 1.0), 0.45));
	if (y > 0.12) {
		// the surface seen from below: rippling light, brightest straight up (the sun's window)
		vec2 p = EYEDIR.xz / (y + 0.08);
		float s = sin(p.x * 2.4 + TIME * 0.7) * sin(p.y * 2.1 - TIME * 0.55) + 0.5 * sin((p.x + p.y) * 4.3 + TIME * 1.1);
		c += vec3(0.12, 0.26, 0.28) * smoothstep(0.2, 1.3, s) * smoothstep(0.12, 0.7, y);
		c += vec3(0.5, 0.8, 0.75) * pow(clamp(y, 0.0, 1.0), 12.0) * 0.6;
	}
	COLOR = c;
}
"""

static func sky(top: Color, hor: Color, deep: Color) -> Sky:
	var sh := Shader.new()
	sh.code = SHADER
	var mt := ShaderMaterial.new()
	mt.shader = sh
	mt.set_shader_parameter("top", top)
	mt.set_shader_parameter("hor", hor)
	mt.set_shader_parameter("deep", deep)
	var s := Sky.new()
	s.sky_material = mt
	s.radiance_size = Sky.RADIANCE_SIZE_32
	return s
