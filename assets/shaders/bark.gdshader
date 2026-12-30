shader_type spatial;

#include "res://assets/shaders/wind.gdshaderinc"

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float sway = 0.45;
// Moss on the shaded side near the ground.
uniform float moss = 0.0;

varying vec3 local_position;
varying vec3 world_normal;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world += wind_offset(origin + VERTEX * 0.6, COLOR.g, sway);
	local_position = VERTEX;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL) + vec3(0.0001));
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}

void fragment() {
	vec3 detail = texture(surface, UV).rgb;
	vec3 color = texture(albedo, UV).rgb * tint;
	float covered = moss * smoothstep(0.35, 0.95, dot(world_normal, vec3(-0.35, 0.45, -0.75)) + 0.35
			+ detail.g * 0.5 - local_position.y * 0.16);
	ALBEDO = mix(color, vec3(0.085, 0.115, 0.030) * (0.55 + detail.r), covered);
	ROUGHNESS = mix(detail.b, 0.95, covered);
	NORMAL_MAP = vec3(detail.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.7;
	SPECULAR = 0.3;
	// Darkens the foot of the trunk where it meets the ground.
	AO = clamp(0.35 + local_position.y * 0.9, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.4;
}
