shader_type spatial;
render_mode cull_disabled;
// Locks of hair, feathers and fronds: small cards that carry a drawn shape.

#include "res://assets/shaders/creature.gdshaderinc"

uniform sampler2D shape : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float relief_depth = 0.0;
uniform bool is_colored = false; // The picture has its own colours, rather than only shading.
uniform float base_roughness = 0.78;
uniform float shine = 0.12;
uniform float stretch = 0.5; // Highlights run across hair.
uniform float light_through = 0.35;
uniform float looseness = 1.0;

varying float place;
varying float lone;
varying float shade;

void vertex() {
	place = UV.y;
	lone = UV2.x;
	shade = CUSTOM0.w;
	float loose = place * place * COLOR.a * looseness;
	vec3 drift = sway.xyz;
	drift += vec3(sin(TIME * 1.9 + lone * 6.3), sin(TIME * 1.3 + lone * 4.1) * 0.5, cos(TIME * 1.6 + lone * 5.2)) * 0.05;
	VERTEX += drift * loose * 0.10;
}

void fragment() {
	vec4 picture = texture(shape, UV);
	// Thin shapes fade out in small mipmaps; widening them keeps a coat full from afar.
	float level = textureQueryLod(shape, UV).y;
	ALPHA = picture.a * (1.0 + max(level, 0.0) * 0.15);
	ALPHA_SCISSOR_THRESHOLD = 0.36;
	ALPHA_ANTIALIASING_EDGE = 0.2;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(shape, 0));
	vec3 color = apply_genes(COLOR.rgb) * (0.80 + 0.40 * lone);
	vec3 tint = is_colored ? picture.rgb * (0.55 + 3.2 * dot(color, vec3(0.33))) : color * (0.45 + 0.75 * picture.r);
	ALBEDO = tint * mix(0.45, 1.05, smoothstep(0.0, 0.6, place));
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = relief_depth;
	ROUGHNESS = base_roughness;
	SPECULAR = shine;
	ANISOTROPY = stretch;
	BACKLIGHT = tint * light_through;
	AO = shade * mix(0.5, 1.0, smoothstep(0.0, 0.5, place));
	AO_LIGHT_AFFECT = 0.4;
	EMISSION = glow_light(apply_genes(COLOR.rgb), UV2.y, vec3(UV * 3.0, lone * 7.0));
}
