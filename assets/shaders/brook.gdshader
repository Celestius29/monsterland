shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_draw_always;

// Running water in a narrow bed. UV.x goes across in metres and UV.y along, so the
// surface is drawn down its bed wherever that turns. COLOR.r is how steeply it falls,
// COLOR.g how much a fall churns it, COLOR.b how near the edge is (1 in the middle).

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D ripples : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lace : filter_linear_mipmap, repeat_enable;
uniform float max_sight = 12.0;
global uniform float daylight;

varying vec4 tint;
varying vec3 up;

void vertex() {
	tint = CUSTOM0;
	tint.rgb = pow(tint.rgb, vec3(2.2));
	up = NORMAL;
}

float scene_distance(vec2 uv, mat4 inverse_projection) {
	vec4 position = inverse_projection * vec4(uv * 2.0 - 1.0, textureLod(depth, uv, 0.0).r, 1.0);
	return -position.z / position.w;
}

void fragment() {
	float steep = COLOR.r;
	float churn = COLOR.g;
	// Two speeds are blended, because one speed that changes along the way would tear
	// the pattern apart.
	vec3 calm = texture(ripples, vec2(UV.x * 0.30, UV.y * 0.20 - TIME * 0.24)).rgb * 2.0 - 1.0;
	calm += (texture(ripples, vec2(UV.x * 0.55 + 0.4, UV.y * 0.42 - TIME * 0.38)).rgb * 2.0 - 1.0) * 0.6;
	vec3 fast = texture(ripples, vec2(UV.x * 0.55, UV.y * 0.16 - TIME * 0.72)).rgb * 2.0 - 1.0;
	vec3 small = mix(calm, fast * 1.6, steep);
	vec3 normal = normalize(up + vec3(small.x, 0.0, small.y) * mix(0.22, 0.42, max(steep, churn)));
	NORMAL = normalize((VIEW_MATRIX * vec4(FRONT_FACING ? normal : -normal, 0.0)).xyz);

	float surface_distance = -VERTEX.z;
	vec2 bent = SCREEN_UV + small.xy * 0.035 / max(surface_distance * 0.4, 1.0);
	float behind = scene_distance(bent, INV_PROJECTION_MATRIX);
	if (behind < surface_distance) {
		bent = SCREEN_UV;
		behind = scene_distance(bent, INV_PROJECTION_MATRIX);
	}
	float thickness = max(behind - surface_distance, 0.0);
	vec3 seen = textureLod(screen, bent, 0.0).rgb;
	float murk = 1.0 - exp(-min(thickness, 1.5) / (tint.a * max_sight * 0.55));
	seen *= exp(-min(thickness, 1.5) * vec3(0.42, 0.12, 0.10));
	// Light thrown on the stones.
	float web = min(texture(lace, UV * 0.55 + vec2(0.0, -TIME * 0.10)).r, texture(lace, UV * 0.70 + vec2(TIME * 0.03, -TIME * 0.16)).r);
	seen *= 1.0 + web * web * 2.0 * daylight * (1.0 - steep) * smoothstep(0.03, 0.2, thickness);

	float slow_foam = texture(lace, vec2(UV.x * 0.8, UV.y * 0.42 - TIME * 0.42)).r * 0.6 + texture(lace, vec2(UV.x * 1.7 + 0.3, UV.y * 0.9 - TIME * 0.95)).r * 0.5;
	// Falling water is drawn out into threads.
	float threads = texture(lace, vec2(UV.x * 1.5, UV.y * 0.13 - TIME * 0.80)).r * 0.55 + texture(lace, vec2(UV.x * 3.4 + 0.2, UV.y * 0.22 - TIME * 1.25)).r * 0.55
			+ texture(ripples, vec2(UV.x * 0.9, UV.y * 0.05 - TIME * 0.31)).r * 0.35;
	float foam = smoothstep(0.88, 1.2, slow_foam + churn * 0.95 + (1.0 - COLOR.b) * 0.10) * (0.35 + churn * 0.65);
	foam = mix(foam, smoothstep(0.22, 0.85, threads) * 0.9, smoothstep(0.15, 0.7, steep));
	foam *= smoothstep(0.0, 0.25, COLOR.b + (1.0 - steep));
	float film = smoothstep(0.0, 0.05, thickness);

	ALBEDO = (tint.rgb * murk * (1.0 - foam) + vec3(0.60, 0.65, 0.66) * foam) * film;
	EMISSION = seen * mix(1.0, (1.0 - murk) * (1.0 - foam), film);
	ROUGHNESS = mix(0.06, 0.75, foam);
	SPECULAR = 0.5 * film;
	METALLIC = 0.0;
}
