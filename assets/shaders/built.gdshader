shader_type spatial;
// Timber, stone, thatch and leather. UVs are in metres and vertex colour is shade.

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float tiling = 0.5;

void vertex() {
	vec3 helper = abs(NORMAL.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	TANGENT = normalize(cross(helper, NORMAL));
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}

void fragment() {
	vec2 at = UV * tiling;
	vec3 detail = texture(surface, at).rgb;
	ALBEDO = texture(albedo, at).rgb * tint * COLOR.rgb;
	ROUGHNESS = detail.b;
	NORMAL_MAP = vec3(detail.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.3;
}
