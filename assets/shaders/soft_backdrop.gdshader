shader_type canvas_item;
// The title picture out of focus and in shade, so that whoever stands before it is what
// one looks at.

void fragment() {
	vec3 sum = vec3(0.0);
	float weight = 0.0;
	for (int i = 0; i < 40; i++) {
		float angle = float(i) * 2.39996;
		float reach = sqrt((float(i) + 0.5) / 40.0) * 0.028;
		vec2 at = UV + vec2(cos(angle), sin(angle) * 1.7) * reach;
		sum += textureLod(TEXTURE, at, 3.0).rgb;
		weight += 1.0;
	}
	vec3 color = sum / weight;
	color = mix(vec3(dot(color, vec3(0.3, 0.6, 0.1))), color, 0.75);
	float edge = smoothstep(1.05, 0.15, distance(UV, vec2(0.5, 0.45)));
	COLOR = vec4(color * mix(0.16, 0.95, edge), 1.0);
}
