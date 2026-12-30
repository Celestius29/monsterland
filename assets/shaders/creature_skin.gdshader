shader_type spatial;
// Bare skin, hide, horn and claws, and the skin under fur.

#include "res://assets/shaders/creature.gdshaderinc"

uniform float detail_scale = 90.0;
uniform float bumpiness = 0.55;
uniform float base_roughness = 0.62;
uniform float scatter = 0.12;

varying vec3 rest;
varying float shade;

void vertex() {
	rest = vec3(UV, UV2.x);
	shade = CUSTOM0.w;
}

void fragment() {
	float near = 1.0 - smoothstep(5.0, 18.0, -VERTEX.z);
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
	NORMAL = normalize(abs(det) * NORMAL - gradient * bumpiness * near / detail_scale);
	vec3 color = apply_genes(COLOR.rgb);
	// Skin under fur is darker, because the coat shades it.
	ALBEDO = color * (0.80 + 0.35 * height * 0.66) * mix(1.0, 0.55, smoothstep(0.0, 0.3, COLOR.a) * near);
	ROUGHNESS = clamp(base_roughness + 0.25 * coarse, 0.0, 1.0);
	SPECULAR = 0.35;
	SSS_STRENGTH = scatter;
	AO = shade;
	AO_LIGHT_AFFECT = 0.35;
	EMISSION = glow_light(color, UV2.y, rest);
}
