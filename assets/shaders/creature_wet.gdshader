shader_type spatial;
// Smooth, wet, finely scaled skin of water creatures.

#include "res://assets/shaders/creature.gdshaderinc"

uniform sampler2D scales : filter_linear_mipmap_anisotropic, repeat_enable; // Normal xy, height, tone.
uniform float scale_density = 5.0;
uniform float base_roughness = 0.30;

varying vec3 rest;
varying vec3 rest_normal;
varying float shade;

void vertex() {
	rest = vec3(UV, UV2.x);
	rest_normal = CUSTOM0.xyz;
	shade = CUSTOM0.w;
}

void fragment() {
	vec2 at = facing_uv(rest, rest_normal);
	vec4 scale = texture(scales, vec2(at.y, at.x) * scale_density);
	// Scales run along the back and flanks and give way to bare skin below.
	float scaled = smoothstep(-0.35, 0.25, rest_normal.y) * 0.9;
	vec2 slope = (scale.rg * 2.0 - 1.0) * 0.55 * scaled;
	NORMAL = normalize(NORMAL + TANGENT * slope.y + BINORMAL * slope.x);
	vec3 color = apply_genes(COLOR.rgb);
	float mottle = value_noise(rest * 38.0) * 0.6 + value_noise(rest * 120.0) * 0.4;
	ALBEDO = color * (0.78 + 0.40 * mottle) * mix(1.0, 0.70 + 0.45 * scale.b * scale.a, scaled);
	ROUGHNESS = clamp(base_roughness + 0.22 * (mottle - 0.5) + 0.12 * scaled * (1.0 - scale.b), 0.05, 1.0);
	SPECULAR = 0.55;
	CLEARCOAT = 0.55;
	CLEARCOAT_ROUGHNESS = 0.18;
	SSS_STRENGTH = 0.22;
	AO = shade;
	AO_LIGHT_AFFECT = 0.3;
	EMISSION = glow_light(color, UV2.y, rest);
}
