shader_type spatial;

#include "res://assets/shaders/wind.gdshaderinc"

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float sway = 0.45;

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world += wind_offset(origin + VERTEX * 0.6, COLOR.g, sway);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL) + vec3(0.0001));
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}

void fragment() {
	vec3 detail = texture(surface, UV).rgb;
	ALBEDO = texture(albedo, UV).rgb * 1.15;
	ROUGHNESS = detail.b;
	NORMAL_MAP = vec3(detail.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.6;
	// Darkens the foot of the trunk where it meets the ground.
	AO = clamp(0.35 + COLOR.g * 60.0, 0.0, 1.0);
}
