// Shared sway for everything that grows. `flex` is 0 at the root and 1 at the tip.

global uniform vec3 player_position;

vec3 wind_offset(vec3 world_position, float flex, float strength) {
	float gust = sin(dot(world_position.xz, vec2(0.05, 0.035)) - TIME * 0.9) * 0.5 + 0.5;
	float flutter = sin(TIME * 2.7 + world_position.x * 0.9 + world_position.z * 0.7);
	vec2 drift = vec2(0.8, 0.45) * (gust * 0.9 + 0.15) + vec2(0.25, -0.3) * flutter * (0.3 + gust);
	return vec3(drift.x, -0.15 * length(drift), drift.y) * flex * strength;
}
