shader_type spatial;
render_mode cull_disabled;
// Leaves and petals modelled one by one and coloured in the vertices. They sway more
// the higher they stand, so the same leaf lies still on a table.

#include "res://assets/shaders/wind.gdshaderinc"

uniform float roughness = 0.62;
uniform float specular = 0.25;
uniform float glow = 0.0;
uniform vec3 light_through = vec3(0.95, 1.0, 0.4);

varying vec3 spot;

void vertex() {
	spot = VERTEX;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float flex = smoothstep(0.08, 1.2, VERTEX.y);
	world += wind_offset(MODEL_MATRIX[3].xyz + VERTEX * 0.6, flex, 0.22);
	world += NORMAL * sin(TIME * 4.3 + dot(VERTEX, vec3(13.0, 9.0, 17.0))) * 0.010 * flex;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	// Fine mottling, so that no leaf is one flat colour.
	float speck = sin(spot.x * 410.0 + sin(spot.z * 290.0) * 2.0) * sin(spot.z * 370.0 + sin(spot.y * 330.0) * 2.0);
	ALBEDO = COLOR.rgb * (1.0 + 0.09 * speck);
	ROUGHNESS = roughness + 0.08 * speck;
	SPECULAR = specular;
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	BACKLIGHT = COLOR.rgb * light_through * 0.4;
	EMISSION = COLOR.rgb * glow;
}
