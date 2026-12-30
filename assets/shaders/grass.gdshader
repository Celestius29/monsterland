shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Tufts of single blades. UV.x runs across a blade and UV.y up it. Vertex colour:
// R differs per blade, G is one for seed heads.

#include "res://assets/shaders/wind.gdshaderinc"
#include "res://assets/shaders/ground_tint.gdshaderinc"

uniform float fade_start = 44.0;
uniform float fade_end = 70.0;

varying float height;
varying vec3 blade_color;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float random = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	height = UV.y;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float view_distance = distance(origin, CAMERA_POSITION_WORLD);
	// Thin blades would flicker far away, so they widen with distance.
	vec3 across = normalize((MODEL_MATRIX * vec4(TANGENT, 0.0)).xyz);
	world += across * (UV.x - 0.5) * (1.0 - height * 0.8) * clamp(view_distance - 7.0, 0.0, 60.0) * 0.0009;
	// Shrink into the ground with distance rather than popping out of view.
	float shown = 1.0 - smoothstep(fade_start, fade_end, view_distance + random * 12.0);
	// Blades right before the camera would fill the view.
	shown *= mix(0.12, 1.0, smoothstep(0.5, 2.4, view_distance));
	world.y = mix(origin.y - 0.02, world.y, shown);
	world += wind_offset(origin + VERTEX * 0.5, height * height, 0.30);
	// Bend away from the player's feet.
	vec3 away = world - player_position;
	float push = (1.0 - smoothstep(0.2, 1.0, length(away.xz))) * (1.0 - smoothstep(0.5, 1.8, abs(away.y)));
	world.xz += normalize(away.xz + vec2(0.001)) * push * height * 0.5;
	world.y -= push * height * 0.35;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	// Up close each blade catches the light by itself. Further out they act as a field.
	vec3 facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 shared = normalize(mix(facing, vec3(0.0, 1.0, 0.0), mix(0.70, 0.95, smoothstep(3.0, 20.0, view_distance))));
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(shared, 0.0)).xyz);

	vec3 tint = ground_tint(fract((origin.xz + 0.001) / 16.0));
	vec3 dry = vec3(0.36, 0.29, 0.135);
	float dryness = smoothstep(0.72, 1.0, COLOR.r) * 0.75 + smoothstep(0.7, 1.0, random) * 0.18;
	blade_color = mix(tint * mix(0.72, 1.28, fract(COLOR.r * 7.3)), dry, dryness);
	blade_color = mix(blade_color, dry * 1.25, COLOR.g);
}

void fragment() {
	vec3 color = blade_color * mix(0.50, 1.25, height);
	ALBEDO = color * (0.90 + 0.10 * smoothstep(0.0, 0.25, abs(UV.x - 0.5)));
	BACKLIGHT = color * vec3(0.90, 0.95, 0.45) * height;
	ROUGHNESS = 0.55;
	SPECULAR = 0.28 * height;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	NORMAL = normalize(NORMAL * sign(dot(NORMAL, up) + 0.0001));
	AO = mix(0.35, 1.0, height);
	AO_LIGHT_AFFECT = 0.35;
}
