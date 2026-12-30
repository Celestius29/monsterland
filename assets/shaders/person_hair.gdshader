shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// Hair and beards, drawn as cards of strands.

#include "res://assets/shaders/person.gdshaderinc"

// Brightness in red, strand coverage in alpha.
uniform sampler2D strands : filter_linear_mipmap_anisotropic;
uniform vec3 color : source_color = vec3(0.12, 0.07, 0.04);
uniform vec3 tips : source_color = vec3(0.16, 0.10, 0.06);
uniform float cut = 0.36;
uniform float shine = 0.6;

varying float height;

void vertex() {
	height = UV.y;
}

void fragment() {
	vec4 strand = texture(strands, UV);
	float shade = clamp(strand.r * 2.0, 0.0, 2.0);
	// Hair is a mass of strands: the gaps between them are deep, the ridges catch light.
	float depth = pow(shade * 0.5, 1.5) * 2.83;
	ALBEDO = mix(color, tips, smoothstep(0.35, 0.95, height)) * mix(0.16, 1.55, clamp(depth * 0.55, 0.0, 1.2));
	ALPHA = strand.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	ALPHA_ANTIALIASING_EDGE = 0.25;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(strands, 0));
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = clamp(0.92 - 0.26 * shade * shine, 0.5, 1.0);
	SPECULAR = 0.10 + 0.14 * shine * shade;
	AO = clamp(0.35 + depth * 0.6, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.5;
	BACKLIGHT = color * 0.25;
}
