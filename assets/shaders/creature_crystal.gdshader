shader_type spatial;
// Ice and crystal: glassy faces, light held inside, and frost near the root.

#include "res://assets/shaders/creature.gdshaderinc"

varying vec3 rest;

void vertex() {
	rest = vec3(UV, UV2.x);
}

void fragment() {
	vec3 color = apply_genes(COLOR.rgb);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// Cracks and bubbles deeper in, shifted by the view so that they seem to lie inside.
	vec3 inside = rest * 55.0 + VIEW * (1.0 - facing) * 1.5;
	float flaw = value_noise(inside) * 0.6 + value_noise(inside * 2.7) * 0.4;
	float frost = value_noise(rest * 160.0);
	float root = 1.0 - smoothstep(0.02, 0.20, UV2.y);
	ALBEDO = mix(color * (0.35 + 0.75 * flaw), vec3(0.85, 0.90, 0.95), root * 0.35 * frost);
	ROUGHNESS = mix(0.05, 0.6, root * frost) + 0.08 * flaw;
	SPECULAR = 0.8;
	CLEARCOAT = 0.8;
	CLEARCOAT_ROUGHNESS = 0.05;
	BACKLIGHT = color * 0.7;
	RIM = 0.4;
	RIM_TINT = 0.5;
	EMISSION = color * (UV2.y * (0.5 + 0.7 * flaw) * (0.35 + sway.w) + 0.10 * pow(1.0 - facing, 3.0));
}
