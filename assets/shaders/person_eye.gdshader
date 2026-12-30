shader_type spatial;
// A wet eye whose iris can be any colour.

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 iris : source_color = vec3(0.25, 0.4, 0.5);
const vec2 LEFT = vec2(0.293, 0.701);
const vec2 RIGHT = vec2(0.707, 0.295);
const float IRIS_SIZE = 0.113;

void fragment() {
	vec3 seen = texture(picture, UV).rgb;
	float away = min(distance(UV, LEFT), distance(UV, RIGHT));
	float inside = 1.0 - smoothstep(IRIS_SIZE * 0.92, IRIS_SIZE * 1.04, away);
	float light = dot(seen, vec3(0.33));
	ALBEDO = mix(seen * vec3(0.90, 0.87, 0.85), iris * light * 2.6, inside);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	CLEARCOAT = 0.6;
	CLEARCOAT_ROUGHNESS = 0.03;
}
