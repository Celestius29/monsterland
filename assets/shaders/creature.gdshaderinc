// Shared by creature skin and fur. UV and UV2.x hold the unposed position.

instance uniform vec4 genes = vec4(0.0, 1.0, 1.0, 0.0); // Hue shift, brightness, fur length, hurt flash.

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x), mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x), mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec3 apply_genes(vec3 color) {
	// Rotates hue around the grey axis.
	const vec3 grey = vec3(0.57735);
	float c = cos(genes.x);
	color = color * c + cross(grey, color) * sin(genes.x) + grey * dot(grey, color) * (1.0 - c);
	return mix(max(color, 0.0) * genes.y, vec3(1.0, 0.18, 0.10), genes.w * 0.6);
}
