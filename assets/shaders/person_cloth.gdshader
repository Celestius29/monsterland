shader_type spatial;
render_mode cull_disabled;
// Cloth, leather and fur trim, dyed any colour. Folds come from the garment's own
// picture and the weave from a scanned fabric laid over it.

#include "res://assets/shaders/person.gdshaderinc"

uniform sampler2D folds : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D folds_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float weave_scale = 8.0;
uniform float fold_strength = 1.0;
uniform vec3 color : source_color = vec3(0.5);
uniform float roughness = 0.9;
uniform float sheen = 0.0;
uniform float metallic = 0.0;
uniform float wear : hint_range(0.0, 1.0) = 0.3;

varying float hidden;

void vertex() {
	hidden = covered(COLOR);
}

void fragment() {
	if (hidden > 0.98) {
		discard;
	}
	float fold = texture(folds, UV).r * 2.0;
	float thread = texture(weave, UV * weave_scale).r * 2.0;
	float patchy = texture(weave, UV * weave_scale * 0.13).r * 2.0;
	vec3 dyed = color * mix(1.0, fold, 0.75 * fold_strength) * mix(1.0, thread, 0.55);
	ALBEDO = dyed * mix(1.0, patchy, wear);
	vec3 first = texture(folds_normal, UV).rgb * 2.0 - 1.0;
	vec3 second = texture(weave_normal, UV * weave_scale).rgb * 2.0 - 1.0;
	NORMAL_MAP = normalize(vec3(first.xy * fold_strength + second.xy * 0.8, 1.0)) * 0.5 + 0.5;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
		ALBEDO *= 0.6;
	}
	ROUGHNESS = clamp(roughness - 0.12 * (thread - 1.0), 0.2, 1.0);
	SPECULAR = 0.3;
	METALLIC = metallic;
	RIM = sheen;
	RIM_TINT = 0.6;
}
