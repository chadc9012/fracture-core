// A sci-fi energy shield (owner's spec, Dec 25: "a Fresnel effect so the edges glow bright … the center is mostly
// transparent, and … a uniform parameter to flash brightly at the exact 3D coordinate where a bullet hits"). Additive:
// the rim of the shell glows in the shield's colour, its face stays clear; a hit sends a bright splash out from the
// point it struck, rippling and fading over `flash_len` seconds. `idle` keeps a faint rim showing between hits (0: only
// when struck, as an enemy's shield; 1: always, as a ward). scripts/vfx/energy_shield.gd drives it.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 shield_color : source_color = vec3(0.3, 0.75, 1.0);
uniform float fresnel_power = 3.0;
uniform float idle = 0.0;
uniform vec3 hit_pos = vec3(0.0, -1000.0, 0.0);   // world space
uniform float hit_age = 100.0;                    // seconds since the hit (the script counts it)
uniform float flash_len = 0.45;
uniform float strength = 1.0;                     // the shield's charge 0..1 (it dims as it drains)

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fres = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), fresnel_power);
	float age = hit_age;
	float live = clamp(1.0 - age / flash_len, 0.0, 1.0);
	float d = distance(wpos, hit_pos);
	// the splash: bright at the strike, a ring running out from it
	float spot = exp(-d * d * 6.0) * live;
	float ring = exp(-pow((d - age * 3.5) * 5.0, 2.0)) * live;
	// a faint hex-ish shimmer so the face isn't a flat colour
	float grid = 0.5 + 0.5 * sin(wpos.x * 22.0 + TIME * 2.0) * sin(wpos.y * 22.0 - TIME * 1.5) * sin(wpos.z * 22.0);
	float rim = fres * (idle * 0.6 + live * 1.4);
	float a = (rim + spot * 2.5 + ring * 1.2 + fres * grid * live * 0.4) * strength;
	ALBEDO = shield_color * a;
	ALPHA = clamp(a, 0.0, 1.0);
}
