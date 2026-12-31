shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// A fire of three tongues on one card. The card turns to the eye but stays
// upright, so the flame of a slanting torch still climbs.

uniform float brightness = 1.5;

varying flat float seed;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec3 across = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	float size = length(MODEL_MATRIX[0].xyz);
	seed = fract(dot(floor(NODE_POSITION_WORLD * 2.0), vec3(0.137, 0.291, 0.463))) * 40.0;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(across * size, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(cross(across, vec3(0.0, 1.0, 0.0)) * size, 0.0), MODEL_MATRIX[3]);
}

// How deep inside a tongue a point lies: 0 at its edge, 1 in its heart.
float tongue(vec2 at, float foot, float tall, float wide, float turn) {
	float up = at.y / tall;
	if (up <= 0.0 || up >= 1.0) {
		return 0.0;
	}
	float sway = (noise(vec2(up * 1.7 - TIME * 1.9, turn + seed)) - 0.5) * 0.75 * up;
	float ragged = (noise(vec2(at.x * 5.0 + turn, at.y * 4.2 - TIME * 3.4 + seed)) - 0.5) * 0.9 * up;
	float reach = wide * smoothstep(-0.16, 0.20, up) * pow(1.0 - up, 0.8);
	return clamp(1.0 - abs(at.x - foot * (1.0 - up * 0.6) + sway * wide) / max(reach, 0.001) + ragged, 0.0, 1.0);
}

void fragment() {
	vec2 at = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	float flicker = 0.88 + 0.12 * noise(vec2(TIME * 5.0, seed));
	float deep = tongue(at, 0.0, 0.98 * flicker, 0.48, 0.0);
	deep = max(deep, tongue(at, -0.34, 0.62 * flicker, 0.34, 7.3));
	deep = max(deep, tongue(at, 0.33, 0.70 * flicker, 0.34, 15.1));
	float heat = deep * (1.0 - at.y * 0.55);
	vec3 glow = mix(vec3(0.85, 0.10, 0.01), vec3(1.0, 0.36, 0.05), smoothstep(0.05, 0.35, heat));
	glow = mix(glow, vec3(1.0, 0.70, 0.26), smoothstep(0.35, 0.80, heat));
	float cover = smoothstep(0.02, 0.30, deep) * smoothstep(0.0, 0.06, at.y);
	ALBEDO = glow * brightness * cover * (0.75 + 0.5 * heat);
	ALPHA = cover * 0.55;
}
