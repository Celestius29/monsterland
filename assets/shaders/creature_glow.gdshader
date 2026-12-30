shader_type spatial;
render_mode cull_disabled;
// Living flame, ice and crystal growths.

#include "res://assets/shaders/creature.gdshaderinc"

uniform float strength = 2.4;

varying vec3 rest;

void vertex() {
	rest = vec3(UV, UV2.x);
	VERTEX += NORMAL * 0.012 * sin(TIME * 7.0 + rest.y * 40.0 + rest.z * 25.0);
}

void fragment() {
	vec3 color = apply_genes(COLOR.rgb);
	float flicker = 0.80 + 0.35 * value_noise(rest * 24.0 - vec3(0.0, TIME * 3.0, 0.0));
	ALBEDO = color * 0.6;
	EMISSION = color * strength * flicker;
	ROUGHNESS = 0.3;
}
