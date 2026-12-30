shader_type spatial;
// Crystals that hold light: dark and glassy face on, glowing towards their edges
// and tips, with veins inside.

varying vec3 inside;

float vein(vec3 p) {
	return abs(sin(p.x * 9.0 + sin(p.y * 7.0) * 1.4) * sin(p.z * 8.0 + sin(p.y * 11.0)));
}

void vertex() {
	inside = VERTEX;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	// Look a little way into the stone along the bent view ray.
	float depth_vein = smoothstep(0.55, 0.0, vein(inside * 1.6 - refract(-VIEW, NORMAL, 0.65) * 0.12));
	float tip = smoothstep(0.1, 1.2, inside.y);
	ALBEDO = mix(vec3(0.03, 0.12, 0.16), vec3(0.30, 0.62, 0.68), edge);
	EMISSION = vec3(0.05, 0.42, 0.55) * (0.35 + depth_vein * 0.9 + edge * 1.1) * (0.45 + tip)
			* (0.88 + 0.12 * sin(TIME * 0.8 + NODE_POSITION_WORLD.x));
	ROUGHNESS = 0.07;
	SPECULAR = 0.75;
	METALLIC = 0.0;
}
