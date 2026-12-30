shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
// Brows and lashes: too fine for hard edges, so they fade softly into the skin.

#include "res://assets/shaders/person.gdshaderinc"

uniform sampler2D strands : filter_linear_mipmap_anisotropic;
uniform vec3 color : source_color = vec3(0.12, 0.07, 0.04);

void fragment() {
	vec4 strand = texture(strands, UV);
	ALBEDO = color * mix(0.7, 1.3, strand.r);
	ALPHA = smoothstep(0.08, 0.85, strand.a) * 0.92;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
