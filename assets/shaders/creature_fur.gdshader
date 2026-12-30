shader_type spatial;
render_mode shadows_disabled;
// One layer of fur. Several are stacked with next_pass, each further out and further
// along the way the hair lies. A layer keeps only strands long enough to reach it, and
// each strand thins towards its tip.

#include "res://assets/shaders/creature.gdshaderinc"

uniform sampler2D strands : filter_linear_mipmap, repeat_enable; // Reach, strand value, clumping.
uniform float layer : hint_range(0.0, 1.0) = 0.5;
uniform float fur_length = 0.045;
uniform float density = 12.5;

varying vec3 rest;
varying vec3 rest_normal;
varying float shade;

void vertex() {
	rest = vec3(UV, UV2.x);
	rest_normal = CUSTOM0.xyz;
	shade = CUSTOM0.w;
	float reach = fur_length * COLOR.a * genes.z;
	// Hair leaves the skin steeply and then lies down.
	float up = layer * (0.80 - 0.42 * layer);
	float along = pow(layer, 1.5) * 1.05;
	vec3 lie = TANGENT + sway.xyz * 0.8;
	lie.x += sin(TIME * 1.7 + rest.z * 6.0) * 0.06;
	VERTEX += (NORMAL * up + lie * along) * reach;
}

void fragment() {
	vec2 at = facing_uv(rest, rest_normal) * density / sqrt(max(genes.z, 0.5));
	vec3 strand = texture(strands, at).rgb;
	float clump = texture(strands, at * 0.17).b;
	float tip = strand.r * (0.72 + 0.65 * clump);
	if (COLOR.a < 0.02 || tip < layer * 0.98 + 0.02) {
		discard;
	}
	vec3 color = apply_genes(COLOR.rgb);
	// Darker towards the root, where little light reaches, and uneven from hair to hair.
	color *= mix(0.40, 1.12, layer) * (0.74 + 0.52 * strand.g) * (0.82 + 0.36 * clump);
	ALBEDO = color;
	ROUGHNESS = 0.68;
	SPECULAR = 0.15 * layer;
	ANISOTROPY = 0.75;
	BACKLIGHT = color * 0.35 * layer;
	AO = shade * mix(0.45, 1.0, layer);
	AO_LIGHT_AFFECT = 0.45;
	EMISSION = glow_light(apply_genes(COLOR.rgb), UV2.y * layer, rest);
}
