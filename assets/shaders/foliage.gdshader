shader_type spatial;
render_mode cull_disabled;
// Leaf cards on trees and bushes. Vertex colour: R shade, G sway, B flutter.

#include "res://assets/shaders/wind.gdshaderinc"

uniform sampler2D card : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D card_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform vec3 light_through = vec3(0.95, 1.0, 0.35);
uniform float sway = 0.45;
uniform float roughness = 0.55;
uniform float snow_cover = 0.0;

varying vec3 tree_tint;
varying vec3 world_position;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world += wind_offset(origin + VERTEX * 0.6, COLOR.g, sway);
	// Each spray trembles on its own, most at its tip.
	world += NORMAL * sin(TIME * 5.1 + dot(VERTEX, vec3(3.1, 2.3, 4.7))) * 0.035 * COLOR.b * COLOR.b;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	world_position = world;
	// No two trees are the same green, and a few turn early.
	float a = fract(sin(dot(floor(origin.xz), vec2(12.98, 78.23))) * 43758.5);
	float b = fract(a * 91.7);
	tree_tint = mix(vec3(0.84, 0.94, 0.88), vec3(1.14, 1.05, 0.80), a) * mix(0.86, 1.10, b);
}

void fragment() {
	vec4 leaf = texture(card, UV);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.40;
	vec3 color = leaf.rgb * tint * tree_tint * mix(0.55, 1.0, COLOR.r);
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float snow = 0.0;
	if (snow_cover > 0.0) {
		float clumps = leaf.g * 2.2 + sin(world_position.x * 3.1) * sin(world_position.z * 2.7) * 0.18;
		snow = smoothstep(0.35, 0.75, clumps + COLOR.r * 0.35 + dot(NORMAL, up) * 0.25 - (1.0 - snow_cover)) * snow_cover;
		color = mix(color, vec3(0.80, 0.85, 0.92), snow);
	}
	ALBEDO = color;
	ROUGHNESS = mix(roughness, 0.85, snow);
	SPECULAR = 0.12;
	NORMAL_MAP = texture(card_normal, UV).rgb;
	NORMAL_MAP_DEPTH = 0.9;
	BACKLIGHT = color * light_through * 0.75 * (1.0 - snow * 0.6);
	AO = mix(0.45, 1.0, COLOR.r);
	AO_LIGHT_AFFECT = 0.25;
}
