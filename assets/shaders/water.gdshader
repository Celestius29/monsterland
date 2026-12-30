shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_draw_always;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D ripples : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 shallow_color : source_color = vec3(0.10, 0.33, 0.32);
uniform vec3 deep_color : source_color = vec3(0.012, 0.055, 0.075);
uniform float clarity = 3.4;
uniform bool is_distant = false;
global uniform vec3 near_area;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float scene_distance(vec2 uv, mat4 inverse_projection) {
	vec4 position = inverse_projection * vec4(uv * 2.0 - 1.0, textureLod(depth, uv, 0.0).r, 1.0);
	return -position.z / position.w;
}

void fragment() {
	if (is_distant && distance(world_position.xz, near_area.xy) < near_area.z) {
		discard;
	}
	vec2 at = world_position.xz;
	vec3 a = texture(ripples, at * 0.09 + TIME * vec2(0.018, 0.011)).rgb * 2.0 - 1.0;
	vec3 b = texture(ripples, at * 0.21 - TIME * vec2(0.013, 0.026)).rgb * 2.0 - 1.0;
	vec3 c = texture(ripples, at * 0.017 + TIME * vec2(-0.004, 0.006)).rgb * 2.0 - 1.0;
	vec2 slope = (a.xy + b.xy * 0.7 + c.xy) * 0.16;
	vec3 normal = normalize(vec3(slope.x, 1.0, slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(FRONT_FACING ? normal : -normal, 0.0)).xyz);

	float surface_distance = -VERTEX.z;
	vec2 bent = SCREEN_UV + slope * 0.16 / max(surface_distance * 0.25, 1.0);
	float behind = scene_distance(bent, INV_PROJECTION_MATRIX);
	if (behind < surface_distance) {
		// The bent ray hit something in front of the water, so look straight through.
		bent = SCREEN_UV;
		behind = scene_distance(bent, INV_PROJECTION_MATRIX);
	}
	float thickness = max(behind - surface_distance, 0.0);
	float murk = 1.0 - exp(-thickness / clarity);
	vec3 seen = textureLod(screen, bent, murk * 2.0).rgb;
	vec3 body = mix(shallow_color, deep_color, 1.0 - exp(-thickness / (clarity * 2.2)));

	float foam_line = 1.0 - smoothstep(0.0, 0.45 + a.x * 0.35, thickness);
	float foam = foam_line * smoothstep(0.1, 0.5, b.x + b.y + 0.55) * 0.55;

	if (!FRONT_FACING) {
		murk = 0.25;
		foam = 0.0;
	}
	ALBEDO = body * murk + vec3(0.75) * foam;
	EMISSION = seen * (1.0 - murk) * (1.0 - foam);
	ROUGHNESS = mix(0.05, 0.6, foam);
	SPECULAR = 0.5;
	METALLIC = 0.0;
}
