shader_type spatial;
render_mode specular_disabled, shadows_disabled;
// One layer of fur. Ten of these are stacked with next_pass, each further out, and
// each keeps only the middle of every strand, so together they read as hair.

#include "res://assets/shaders/creature.gdshaderinc"

uniform float layer : hint_range(0.0, 1.0) = 0.5;
uniform float fur_length = 0.045;
uniform float density = 210.0;

varying vec3 rest;

void vertex() {
	rest = vec3(UV, UV2.x);
	float reach = fur_length * layer * COLOR.a * genes.z;
	vec3 droop = vec3(0.0, -0.45, 0.35) * layer * layer * reach;
	droop.x += sin(TIME * 1.7 + rest.z * 6.0) * 0.12 * layer * reach;
	VERTEX += NORMAL * reach + droop;
}

void fragment() {
	vec3 cell = rest * density;
	// Clumping makes the coat look groomed by movement rather than like velvet.
	float clump = value_noise(rest * density * 0.13);
	float strand = hash13(floor(cell));
	float middle = length(fract(cell) - 0.5);
	float tip = strand * 0.75 + clump * 0.45;
	if (COLOR.a < 0.03 || tip < layer || middle > 0.62 * (1.0 - layer * 0.75)) {
		discard;
	}
	vec3 color = apply_genes(COLOR.rgb);
	ALBEDO = color * (0.42 + 0.78 * layer) * (0.82 + 0.36 * strand);
	ROUGHNESS = 0.85;
	BACKLIGHT = color * 0.30 * layer;
	RIM = 0.35;
	RIM_TINT = 0.8;
	AO = 0.45 + 0.55 * layer;
}
