shader_type spatial;
// Bare rock with bent layers of something else running through it, such as coal.

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D rough : filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 vein : source_color = vec4(0.02, 0.02, 0.025, 1.0);

varying vec3 spot;

float hash(vec3 p) {
	p = fract(p * 0.3183 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	// In metres and turned with the rock, so that no two look the same.
	mat3 turned = mat3(MODEL_MATRIX);
	spot = turned * VERTEX + fract(NODE_POSITION_WORLD * 0.37) * 9.0;
}

void fragment() {
	vec3 stone = texture(albedo, UV).rgb * tint.rgb;
	float layer = dot(spot, normalize(vec3(0.35, 1.0, 0.22))) * 3.4 + noise(spot * 1.7) * 1.9 + noise(spot * 6.0) * 0.35;
	float band = abs(fract(layer) - 0.5) * 2.0;
	float share = smoothstep(0.50, 0.58, band + (noise(spot * 22.0) - 0.5) * 0.30);
	// Coal breaks into small flat faces that catch the light one at a time.
	vec3 cell = floor(spot * 26.0 + noise(spot * 9.0) * 2.0);
	float facet = hash(cell);
	ALBEDO = mix(stone, vein.rgb * (0.7 + facet * 0.9), share);
	ROUGHNESS = mix(texture(rough, UV).g, 0.42 + facet * 0.28, share);
	SPECULAR = mix(0.5, 0.35, share);
	NORMAL_MAP = mix(texture(bumps, UV).rgb, vec3(0.5 + (facet - 0.5) * 0.5, 0.5 + (hash(cell + 3.0) - 0.5) * 0.5, 1.0), share * 0.75);
}
