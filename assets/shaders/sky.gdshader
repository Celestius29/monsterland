shader_type sky;
// Procedural sky: daylight gradient, sunset glow, drifting clouds, stars and moon.
// Colours are chosen by the sun's height, so only the light needs to move.

uniform vec3 sun_direction = vec3(0.0, 1.0, 0.0);
uniform sampler2D cloud_noise : filter_linear_mipmap, repeat_enable;
uniform float cloudiness : hint_range(0.0, 1.0) = 0.45;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float cloud_shape(vec2 plane) {
	float broad = texture(cloud_noise, plane * 0.031 + TIME * 0.0006).r;
	float shape = texture(cloud_noise, plane * 0.085 + TIME * 0.0010).r;
	float fine = texture(cloud_noise, plane * 0.27 + TIME * 0.0016).r;
	float wisps = texture(cloud_noise, plane * 0.83 - TIME * 0.0021).r;
	return broad * 0.42 + shape * 0.36 + fine * 0.15 + wisps * 0.07;
}

void sky() {
	float elevation = sun_direction.y;
	float day = smoothstep(-0.10, 0.22, elevation);
	float dusk = smoothstep(-0.22, 0.02, elevation) * (1.0 - smoothstep(0.05, 0.38, elevation));
	float up = max(EYEDIR.y, 0.0);
	float toward_sun = max(dot(EYEDIR, sun_direction), 0.0);

	vec3 zenith = mix(vec3(0.004, 0.007, 0.018), vec3(0.085, 0.215, 0.53), day);
	vec3 horizon = mix(vec3(0.014, 0.021, 0.042), vec3(0.50, 0.65, 0.82), day);
	horizon = mix(horizon, vec3(0.95, 0.44, 0.17), dusk * (0.25 + 0.75 * pow(toward_sun * 0.5 + 0.5, 3.0)));
	zenith = mix(zenith, vec3(0.13, 0.13, 0.30), dusk * 0.5);
	vec3 color = mix(horizon, zenith, 1.0 - pow(1.0 - up, 3.2));

	color += vec3(1.0, 0.75, 0.45) * pow(toward_sun, 9.0) * 0.22 * (day + dusk);
	color += vec3(1.0, 0.85, 0.65) * pow(toward_sun, 220.0) * 1.2 * (day + dusk);

	vec3 moon_direction = -sun_direction;
	float night = 1.0 - day;
	if (!AT_CUBEMAP_PASS && EYEDIR.y > -0.02) {
		color += vec3(38.0, 30.0, 21.0) * smoothstep(0.99985, 0.99993, dot(EYEDIR, sun_direction));
		float moon = smoothstep(0.99955, 0.99968, dot(EYEDIR, moon_direction));
		color += vec3(0.95, 0.97, 1.0) * moon * 2.2 * night;
		vec3 cell = floor(EYEDIR * 260.0);
		float star = step(0.9985, hash(cell)) * smoothstep(0.65, 0.1, length(fract(EYEDIR * 260.0) - 0.5));
		color += vec3(0.8, 0.9, 1.0) * star * night * night * (0.35 + hash(cell + 7.0)) * smoothstep(0.0, 0.25, up);
	}
	color += vec3(0.25, 0.32, 0.45) * pow(max(dot(EYEDIR, moon_direction), 0.0), 60.0) * 0.12 * night;

	if (EYEDIR.y > 0.012) {
		vec2 plane = EYEDIR.xz / (EYEDIR.y + 0.10);
		float shape = cloud_shape(plane);
		float edge = 0.80 - cloudiness * 0.52;
		float cover = smoothstep(edge, edge + 0.16, shape);
		float thick = smoothstep(edge, edge + 0.38, shape);
		// Compare with the cloud a little nearer the sun: less cloud there means this
		// side is lit, more means it lies in shade.
		vec2 toward = normalize(sun_direction.xz * sign(elevation + 0.05) + vec2(0.0001)) * 0.32;
		float shaded = clamp((cloud_shape(plane + toward) - edge) * 2.6 + thick * 0.35, 0.0, 1.0);
		vec3 lit = mix(vec3(0.022, 0.028, 0.045), vec3(1.10, 1.07, 1.02), day);
		lit = mix(lit, vec3(1.35, 0.60, 0.33), dusk * 0.8);
		vec3 shade = mix(vec3(0.010, 0.014, 0.024), vec3(0.40, 0.46, 0.56), day);
		shade = mix(shade, vec3(0.34, 0.24, 0.32), dusk * 0.7);
		vec3 cloud = mix(lit, shade, shaded * 0.88);
		cloud += lit * pow(toward_sun, 16.0) * (1.0 - thick) * 0.9;
		float haze = smoothstep(0.012, 0.20, EYEDIR.y);
		color = mix(color, mix(horizon, cloud, 0.35 + 0.65 * haze), cover * haze * 0.96);
	}
	if (EYEDIR.y < 0.0) {
		color = mix(horizon, horizon * 0.45, smoothstep(0.0, -0.35, EYEDIR.y));
	}
	COLOR = color;
}
