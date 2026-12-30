shader_type spatial;
render_mode depth_prepass_alpha;
// Mud and slime: glossy, slow-moving, and clear enough to see that something is in it.

#include "res://assets/shaders/creature.gdshaderinc"

varying vec3 rest;
varying float shade;

void vertex() {
	rest = vec3(UV, UV2.x);
	shade = CUSTOM0.w;
	float low = 1.0 - smoothstep(0.0, 0.5, rest.y);
	VERTEX += NORMAL * (sin(TIME * 1.7 + rest.x * 9.0 + rest.z * 7.0) * 0.012
			+ (value_noise(rest * 6.0 + vec3(0.0, TIME * 0.5, 0.0)) - 0.5) * 0.030 * (1.0 - low * 0.6));
}

void fragment() {
	vec3 color = apply_genes(COLOR.rgb);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 inside = rest * 16.0 + VIEW * (1.0 - facing) * 0.8;
	float murk = value_noise(inside + vec3(0.0, -TIME * 0.12, 0.0)) * 0.6 + value_noise(inside * 2.6) * 0.4;
	float bubble = smoothstep(0.80, 0.92, value_noise(inside * 3.4 + vec3(0.0, -TIME * 0.5, 0.0)));
	vec3 bump = vec3(value_noise(rest * 48.0), value_noise(rest.zxy * 48.0), 0.5) - 0.5;
	NORMAL = normalize(NORMAL + bump * 0.22);
	ALBEDO = color * (0.45 + 0.9 * murk) + vec3(0.10, 0.12, 0.05) * bubble;
	ALPHA = clamp(mix(0.80, 1.0, 1.0 - facing) + 0.25 * murk, 0.0, 1.0);
	ROUGHNESS = 0.10 + 0.12 * murk;
	SPECULAR = 0.6;
	CLEARCOAT = 0.8;
	CLEARCOAT_ROUGHNESS = 0.06;
	SSS_STRENGTH = 0.3;
	AO = shade;
	AO_LIGHT_AFFECT = 0.3;
	EMISSION = glow_light(color, UV2.y, rest);
}
