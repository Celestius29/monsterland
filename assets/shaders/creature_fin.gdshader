shader_type spatial;
render_mode cull_disabled;
// Thin skin stretched over ribs. Light shines through it. UV.x counts the ribs.

#include "res://assets/shaders/creature.gdshaderinc"

varying float shade;

void vertex() {
	float loose = UV.y * UV.y;
	VERTEX += (sway.xyz * 0.6 + vec3(sin(TIME * 2.2 + UV.x * 0.7) * 0.10, 0.0, 0.0)) * loose * 0.05;
}

void fragment() {
	float rib = abs(fract(UV.x + 0.5) - 0.5) * 2.0;
	float bone = 1.0 - smoothstep(0.05, 0.32, rib * (0.5 + UV.y));
	// The free edge dips between ribs and is a little torn.
	float torn = 0.10 * (1.0 - pow(1.0 - rib, 2.0)) + 0.05 * value_noise(vec3(UV.x * 7.0, UV2.x * 9.0, 0.0));
	ALPHA = step(UV.y, 1.0 - torn);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 color = apply_genes(COLOR.rgb);
	float veins = value_noise(vec3(UV.x * 5.0, UV.y * 16.0, UV2.x * 5.0));
	ALBEDO = color * mix(0.75 + 0.35 * veins, 0.42, bone * 0.8);
	ROUGHNESS = 0.28;
	SPECULAR = 0.5;
	CLEARCOAT = 0.4;
	CLEARCOAT_ROUGHNESS = 0.2;
	BACKLIGHT = color * (1.0 - bone * 0.8) * 0.9;
	NORMAL = normalize(NORMAL + BINORMAL * (fract(UV.x + 0.5) - 0.5) * 0.6 * (FRONT_FACING ? 1.0 : -1.0));
	EMISSION = glow_light(color, UV2.y, vec3(UV, 0.0));
}
