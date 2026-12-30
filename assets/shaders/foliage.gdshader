shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
// Leaf cards on trees and bushes. Vertex colour: R shade, G sway.

#include "res://assets/shaders/wind.gdshaderinc"

uniform sampler2D card : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float sway = 0.45;

varying float hue_shift;

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world += wind_offset(origin + VERTEX * 0.6, COLOR.g, sway);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	hue_shift = fract(sin(dot(floor(origin.xz), vec2(12.98, 78.23))) * 43758.5);
}

void fragment() {
	vec4 leaf = texture(card, UV);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(card, 0));
	ALBEDO = leaf.rgb * tint * mix(vec3(0.88, 0.95, 0.85), vec3(1.16, 1.05, 0.82), hue_shift) * COLOR.r;
	ROUGHNESS = 0.62;
	SPECULAR = 0.25;
	// Normals describe the crown as a whole, so both sides of a card use them.
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	BACKLIGHT = leaf.rgb * tint * vec3(0.75, 0.85, 0.35) * COLOR.r;
	AO = COLOR.r;
}
