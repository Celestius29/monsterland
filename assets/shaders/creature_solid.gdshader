shader_type spatial;
// Stone and bark that have grown out of a body, projected from the unposed position.

#include "res://assets/shaders/creature.gdshaderinc"

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface : filter_linear_mipmap_anisotropic, repeat_enable; // Normal xy, roughness.
uniform float texture_scale = 3.0;
uniform float moss = 0.0;

varying vec3 rest;
varying vec3 rest_normal;
varying float shade;

void vertex() {
	rest = vec3(UV, UV2.x);
	rest_normal = CUSTOM0.xyz;
	shade = CUSTOM0.w;
}

void fragment() {
	vec3 weight = pow(abs(rest_normal), vec3(6.0));
	weight /= weight.x + weight.y + weight.z;
	vec3 at = rest * texture_scale;
	vec3 picture = texture(albedo, at.zy).rgb * weight.x + texture(albedo, at.xz).rgb * weight.y + texture(albedo, at.xy).rgb * weight.z;
	vec3 detail = texture(surface, at.zy).rgb * weight.x + texture(surface, at.xz).rgb * weight.y + texture(surface, at.xy).rgb * weight.z;
	vec2 slope = detail.rg * 2.0 - 1.0;
	NORMAL = normalize(NORMAL + TANGENT * slope.y * 0.9 + BINORMAL * slope.x * 0.9);
	vec3 color = apply_genes(COLOR.rgb);
	float grey = dot(picture, vec3(0.3, 0.5, 0.2));
	vec3 stone = color * (0.30 + 2.6 * grey);
	float green = moss * smoothstep(0.55, 0.85, rest_normal.y * 0.6 + value_noise(rest * 14.0) * 0.6);
	ALBEDO = mix(stone, vec3(0.055, 0.085, 0.020) * (0.6 + grey * 2.0), green);
	ROUGHNESS = clamp(detail.b * 0.9 + 0.08, 0.0, 1.0);
	SPECULAR = 0.4;
	AO = shade;
	AO_LIGHT_AFFECT = 0.4;
	EMISSION = glow_light(color, UV2.y, rest);
}
