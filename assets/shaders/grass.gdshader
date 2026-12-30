shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, specular_disabled;
// Grass tufts. The card holds four variants side by side in neutral grey-green,
// coloured per biome.

#include "res://assets/shaders/wind.gdshaderinc"

uniform sampler2D card : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float fade_start = 38.0;
uniform float fade_end = 60.0;
instance uniform vec4 tint : source_color = vec4(0.30, 0.42, 0.10, 1.0);

varying float height;
varying vec3 patch_color;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float random = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	height = 1.0 - UV.y;
	UV.x = (UV.x + floor(random * 4.0)) * 0.25;

	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Shrink into the ground with distance rather than popping out of view.
	float shown = 1.0 - smoothstep(fade_start, fade_end, distance(origin, CAMERA_POSITION_WORLD) + random * 10.0);
	world = mix(origin, world, shown);
	world += wind_offset(origin, height * height, 0.26);
	// Bend away from the player's feet.
	vec3 away = world - player_position;
	float push = (1.0 - smoothstep(0.2, 1.0, length(away.xz))) * (1.0 - smoothstep(0.5, 1.8, abs(away.y)));
	world.xz += normalize(away.xz + vec2(0.001)) * push * height * 0.5;
	world.y -= push * height * 0.35;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	patch_color = mix(vec3(0.82, 0.92, 0.80), vec3(1.25, 1.10, 0.90), random);
}

void fragment() {
	vec4 blade = texture(card, UV);
	ALPHA = blade.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	vec3 color = tint.rgb * (0.45 + blade.g * 1.5) * patch_color;
	ALBEDO = color * mix(0.35, 1.15, height);
	BACKLIGHT = color * 0.55 * height;
	ROUGHNESS = 0.9;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	AO = mix(0.4, 1.0, height);
}
