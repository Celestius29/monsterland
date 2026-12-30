shader_type canvas_item;
// Red screen edges when hurt or close to death.

uniform float flash = 0.0;
uniform float low_health = 0.0;

void fragment() {
	float edge = smoothstep(0.35, 0.95, length((UV - 0.5) * vec2(1.25, 1.35)));
	float pulse = 0.55 + 0.2 * sin(TIME * 5.0);
	COLOR = vec4(0.45, 0.03, 0.02, edge * max(flash * 0.75, low_health * pulse));
}
