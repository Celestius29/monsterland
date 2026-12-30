shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, specular_disabled, shadows_disabled;
// Flat stand-ins for trees beyond the detailed chunks.

uniform sampler2D card : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
global uniform vec3 near_area;

varying float height;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	height = 1.0 - UV.y;
	if (distance(origin.xz, near_area.xy) < near_area.z) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec4 leaf = texture(card, UV);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ALBEDO = leaf.rgb * mix(0.6, 1.0, height);
	ROUGHNESS = 0.9;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	BACKLIGHT = leaf.rgb * 0.3;
}
