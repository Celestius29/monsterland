shader_type spatial;
// World-space 1 m grid, so distance, speed and block scale are easy to judge.

uniform vec3 base_color : source_color = vec3(0.5);
uniform vec3 line_color : source_color = vec3(0.3);
uniform float line_width : hint_range(0.0, 0.2) = 0.02;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float grid(vec2 position) {
	vec2 distance_to_line = abs(fract(position - 0.5) - 0.5);
	// Widening by the pixel footprint fades distant lines instead of aliasing.
	vec2 footprint = fwidth(position);
	vec2 line = 1.0 - smoothstep(vec2(line_width), vec2(line_width) + footprint, distance_to_line);
	line *= clamp(1.0 - footprint * 2.0, 0.0, 1.0);
	return max(line.x, line.y);
}

void fragment() {
	vec3 facing = abs(world_normal);
	float line;
	if (facing.y >= facing.x && facing.y >= facing.z) {
		line = grid(world_position.xz);
	} else if (facing.x >= facing.z) {
		line = grid(world_position.zy);
	} else {
		line = grid(world_position.xy);
	}
	ALBEDO = mix(base_color, line_color, line);
	ROUGHNESS = 0.9;
}
