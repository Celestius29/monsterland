shader_type spatial;
// Woven cloth and leather for the traveller, projected from the unposed position.

#include "res://assets/shaders/creature.gdshaderinc"

uniform sampler2D weave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float weave_scale = 3.5;

varying vec3 rest;

void vertex() {
	rest = vec3(UV, UV2.x);
}

void fragment() {
	vec3 facing = abs(cross(dFdx(rest), dFdy(rest)));
	vec2 at = facing.z > facing.x && facing.z > facing.y ? rest.xy : (facing.x > facing.y ? rest.zy : rest.xz);
	vec3 detail = texture(weave, at * weave_scale).rgb;
	float shade = dot(texture(weave_color, at * weave_scale).rgb, vec3(0.33));
	vec3 tangent = normalize(dFdx(VERTEX));
	vec3 bitangent = normalize(cross(NORMAL, tangent));
	vec2 slope = (detail.rg * 2.0 - 1.0) * 0.9;
	NORMAL = normalize(NORMAL + tangent * slope.x + bitangent * slope.y);
	ALBEDO = apply_genes(COLOR.rgb) * (0.55 + shade * 1.1);
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
}
