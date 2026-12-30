// Shared by everything that covers a creature. See tools/creature_sculpt.py for what
// each vertex carries.

instance uniform vec4 genes = vec4(0.0, 1.0, 1.0, 0.0); // Hue shift, brightness, fur length, hurt flash.
instance uniform vec4 sway = vec4(0.0); // Which way loose hair trails, and how strongly markings glow in w.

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

// Embers and lit markings breathe slowly and flicker a little.
vec3 glow_light(vec3 color, float amount, vec3 at) {
	float flicker = 0.78 + 0.34 * value_noise(at * 9.0 - vec3(0.0, TIME * 1.6, 0.0)) + 0.10 * sin(TIME * 1.3);
	return color * amount * flicker * (1.6 + sway.w * 2.4);
}

// Picks the side a surface faces, for textures projected from the unposed position.
vec2 facing_uv(vec3 rest, vec3 rest_normal) {
	vec3 side = abs(rest_normal);
	return side.x > side.y && side.x > side.z ? rest.zy : (side.y > side.z ? rest.xz : rest.xy);
}
