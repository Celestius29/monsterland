shader_type spatial;
render_mode depth_prepass_alpha, cull_back, shadows_disabled;
// Bodies made of shadow or storm cloud. They are thickest where you look straight into
// them and thin out towards the edge, which burns a little.

#include "res://assets/shaders/creature.gdshaderinc"

uniform float thickness : hint_range(0.0, 1.0) = 0.94;
uniform float edge_light = 0.55;

varying vec3 rest;

void vertex() {
	rest = vec3(UV, UV2.x);
	float drift = value_noise(rest * 7.0 + vec3(0.0, -TIME * 0.7, TIME * 0.3));
	VERTEX += NORMAL * (drift - 0.5) * 0.045;
}

void fragment() {
	vec3 color = apply_genes(COLOR.rgb);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float smoke = value_noise(rest * 11.0 + vec3(TIME * 0.25, -TIME * 0.9, 0.0)) * 0.6
			+ value_noise(rest * 27.0 + vec3(0.0, -TIME * 1.6, TIME * 0.4)) * 0.4;
	ALPHA = clamp(thickness * smoothstep(0.0, 0.42, facing) * (0.72 + 0.5 * smoke), 0.0, 1.0);
	ALPHA = max(ALPHA, UV2.y);
	ALBEDO = color * (0.6 + 0.8 * smoke);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	EMISSION = glow_light(color, UV2.y, rest) + color * edge_light * pow(1.0 - facing, 2.0) * smoke;
}
