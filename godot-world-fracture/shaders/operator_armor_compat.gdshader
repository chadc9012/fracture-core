shader_type spatial;
// The owner's Operator armour shader (Dec 25 18:21, "operator_armor_compat.gdshader", Compatibility-safe), as given, with
// his rim-flicker patch (the rim from the smoothly interpolated vertex normal, smoothstepped; NORMAL_MAP keeps the micro
// detail). The mask map is baked per body by tools/bake_armor_masks.py (R armour / cloth, G edge wear, B trim, A AO).
// Added for the game's bodies, nothing else changed: cull_disabled (the bodies were drawn two-sided), the skin tone match
// the rig did in its own shader (from_tone → to_tone on skin texels, skin roughness in his 0.48–0.62 band), and the tints
// default to white because the Meshy textures already carry their colours.
render_mode depth_draw_opaque, diffuse_burley, specular_schlick_ggx, cull_disabled;

group_uniforms Base_Maps;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mask_map : hint_default_white, filter_linear_mipmap, repeat_enable; // R: armor/cloth, G: edge_wear, B: trim, A: ao
uniform sampler2D armor_normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cloth_normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float cloth_tiling : hint_range(1.0, 32.0, 0.5) = 12.0;
uniform bool has_armor_normal = false;

group_uniforms Armor_PBR;
uniform vec3 armor_tint : source_color = vec3(1.0);
uniform vec3 cloth_tint : source_color = vec3(1.0);
uniform float armor_metallic : hint_range(0.0, 1.0) = 0.82;
uniform float armor_roughness : hint_range(0.05, 1.0) = 0.38;
uniform float cloth_roughness : hint_range(0.2, 1.0) = 0.88;

group_uniforms Edge_Wear;
uniform vec3 wear_tint : source_color = vec3(0.88, 0.90, 0.94);
uniform float wear_strength : hint_range(0.0, 1.0) = 0.55;
uniform float wear_roughness : hint_range(0.05, 0.8) = 0.24;

group_uniforms Trim_And_Rim;
uniform vec3 trim_color : source_color = vec3(0.18, 0.88, 1.0);
uniform float trim_energy : hint_range(0.0, 4.0) = 1.6;
uniform vec3 rim_color : source_color = vec3(0.65, 0.82, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.45;
uniform float rim_power : hint_range(1.0, 8.0) = 3.2;
uniform float rim_cloth_factor : hint_range(0.0, 1.0) = 0.35;

group_uniforms Skin;
uniform bool tone_skin = false;
uniform vec3 from_tone = vec3(0.5, 0.35, 0.28);
uniform vec3 to_tone = vec3(0.5, 0.35, 0.28);
uniform float skin_roughness : hint_range(0.3, 0.8) = 0.55;

varying vec3 v_view_normal;

void vertex() {
	// Smoothly interpolated across triangles (less bevel flicker than NORMAL_MAP)
	v_view_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = UV;
	vec3 base_tex = texture(albedo_map, uv).rgb;
	vec4 masks = texture(mask_map, uv);

	float armor_mask = masks.r;
	float edge_wear = masks.g * armor_mask;
	float trim_mask = masks.b;
	float ao = masks.a;

	// skin texels (warm, mid saturation): matched to the face's tone, skin roughness — never armour
	float mx = max(base_tex.r, max(base_tex.g, base_tex.b));
	float mn = min(base_tex.r, min(base_tex.g, base_tex.b));
	float sat = (mx - mn) / (mx + 1e-4);
	float l = dot(base_tex, vec3(0.3, 0.59, 0.11));
	float skin = smoothstep(0.015, 0.05, base_tex.r - base_tex.b) * smoothstep(0.1, 0.2, sat) * (1.0 - smoothstep(0.8, 0.9, sat)) * smoothstep(0.012, 0.035, l) * step(base_tex.b, base_tex.g + 0.04) * (1.0 - armor_mask);
	if (tone_skin) {
		float own_l = dot(from_tone, vec3(0.3, 0.59, 0.11));
		float k = skin * smoothstep(0.25 * own_l, 0.45 * own_l, l);
		base_tex = mix(base_tex, clamp(base_tex * (to_tone / max(from_tone, vec3(0.01))), 0.0, 1.0), k);
	}

	// Blend cloth weave normal (higher tile) and armor normal
	vec3 cloth_n = texture(cloth_normal_map, uv * cloth_tiling).rgb;
	vec3 armor_n = has_armor_normal ? texture(armor_normal_map, uv).rgb : vec3(0.5, 0.5, 1.0);
	cloth_n = mix(cloth_n, armor_n, 0.6);       // the body's own folds under the weave
	cloth_n = mix(cloth_n, armor_n, skin);      // no weave on skin
	NORMAL_MAP = normalize(mix(cloth_n, armor_n, armor_mask));
	NORMAL_MAP_DEPTH = mix(0.65, 1.0, armor_mask);

	// Albedo, metallic, roughness
	vec3 cloth_col = base_tex * cloth_tint;
	vec3 armor_col = base_tex * armor_tint;
	vec3 col = mix(cloth_col, armor_col, armor_mask);

	// Edge wear lifts metallic edges slightly and tightens roughness
	float wear_amt = clamp(edge_wear * wear_strength, 0.0, 1.0);
	col = mix(col, wear_tint * (0.65 + 0.35 * base_tex), wear_amt);

	float metallic_val = mix(0.0, armor_metallic, armor_mask);
	metallic_val = mix(metallic_val, max(metallic_val, 0.85), wear_amt * 0.6);

	float rough_val = mix(cloth_roughness, armor_roughness, armor_mask);
	rough_val = mix(rough_val, wear_roughness, wear_amt);
	rough_val = mix(rough_val, skin_roughness, skin);

	ALBEDO = col * ao;
	METALLIC = metallic_val;
	ROUGHNESS = rough_val;
	AO = ao;
	AO_LIGHT_AFFECT = 0.7;

	// View-space Fresnel rim from the smooth normal (his flicker fix); armour more than cloth
	vec3 view_dir = normalize(VIEW);
	vec3 smooth_n = normalize(v_view_normal);
	float ndotv_rim = clamp(dot(smooth_n, view_dir), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv_rim, max(rim_power, 1.0));
	fresnel = smoothstep(0.05, 0.95, fresnel);
	float rim_weight = mix(rim_cloth_factor, 1.0, armor_mask);
	vec3 rim_term = rim_color * fresnel * rim_strength * rim_weight * ao;

	// Foundry trim emission
	vec3 trim_term = trim_color * trim_energy * trim_mask;

	EMISSION = rim_term + trim_term;
}
