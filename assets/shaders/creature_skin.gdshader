shader_type spatial;

#include "res://assets/shaders/creature.gdshaderinc"

uniform float detail_scale = 60.0;
uniform float bumpiness = 0.55;
uniform float base_roughness = 0.62;

varying vec3 rest;

void vertex() {
	rest = vec3(UV, UV2.x);
}

void fragment() {
	float fine = value_noise(rest * detail_scale);
	float coarse = value_noise(rest * detail_scale * 0.28);
	float height = fine * 0.5 + coarse;
	// Bump from the height's screen-space slope, since bodies have no texture layout.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 gradient = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	float near = 1.0 - smoothstep(4.0, 16.0, -VERTEX.z);
	NORMAL = normalize(abs(det) * NORMAL - gradient * bumpiness * near / detail_scale);
	// Skin under fur is darker, because the coat shades it.
	ALBEDO = apply_genes(COLOR.rgb) * (0.80 + 0.35 * height * 0.66) * mix(1.0, 0.62, COLOR.a * near);
	ROUGHNESS = clamp(base_roughness + 0.25 * coarse, 0.0, 1.0);
	SPECULAR = 0.35;
	RIM = 0.25 * COLOR.a;
	RIM_TINT = 0.7;
}
