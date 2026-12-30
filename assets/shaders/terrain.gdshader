shader_type spatial;
// Blends up to eight ground materials with triplanar projection, so tunnels and
// cliffs are textured as well as flat ground.

#include "res://assets/shaders/ground_tint.gdshaderinc"

uniform sampler2DArray albedo_layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// RG normal, B roughness.
uniform sampler2DArray surface_layers : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D variation : filter_linear_mipmap, repeat_enable;
uniform vec3 tints[8];
// How far each layer takes on the colour of the plants growing on it.
uniform float living[8];
uniform float sea_level = 40.0;
// Distant terrain sets this, and is cut away where detailed chunks are shown.
uniform bool is_distant = false;
global uniform vec3 near_area;

varying vec3 local_position;
varying vec3 world_position;
varying vec3 world_normal;
varying vec4 weights_a;
varying vec4 weights_b;

void vertex() {
	local_position = VERTEX;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = NORMAL;
	weights_a = COLOR;
	weights_b = CUSTOM0;
}

void fragment() {
	if (is_distant && distance(world_position.xz, near_area.xy) < near_area.z) {
		discard;
	}
	vec3 normal = normalize(world_normal);
	vec3 axis = pow(abs(normal), vec3(6.0));
	axis /= axis.x + axis.y + axis.z;

	// Two texture sizes: the coarse one takes over far away and hides repetition.
	// Both divide the 16 m chunk evenly, so local coordinates tile without seams
	// and stay precise far from the origin.
	float view_distance = length(VERTEX);
	float coarse = is_distant ? 1.0 : smoothstep(12.0, 70.0, view_distance) * 0.75 + 0.12;
	vec3 variation_sample = texture(variation, world_position.xz * 0.013).rgb;

	vec3 fine_at = local_position / 4.0;
	vec3 coarse_at = local_position / 16.0;
	vec3 fine_dx = dFdx(fine_at);
	vec3 fine_dy = dFdy(fine_at);

	vec3 plant_color = ground_tint(clamp(local_position.xz / (is_distant ? 128.0 : 16.0), 0.0, 1.0));
	vec3 color = vec3(0.0);
	vec3 bump = vec3(0.0);
	float roughness = 0.0;
	float total = 0.0;
	for (int layer = 0; layer < 8; layer++) {
		float weight = layer < 4 ? weights_a[layer] : weights_b[layer - 4];
		if (weight < 0.02) {
			continue;
		}
		vec3 layer_color = vec3(0.0);
		vec3 layer_bump = vec3(0.0);
		float layer_roughness = 0.0;
		for (int plane = 0; plane < 3; plane++) {
			float share = axis[plane];
			if (share < 0.03) {
				continue;
			}
			vec2 uv = plane == 0 ? vec2(fine_at.z, -fine_at.y) : (plane == 1 ? fine_at.xz : vec2(fine_at.x, -fine_at.y));
			vec2 dx = plane == 0 ? vec2(fine_dx.z, -fine_dx.y) : (plane == 1 ? fine_dx.xz : vec2(fine_dx.x, -fine_dx.y));
			vec2 dy = plane == 0 ? vec2(fine_dy.z, -fine_dy.y) : (plane == 1 ? fine_dy.xz : vec2(fine_dy.x, -fine_dy.y));
			vec3 albedo = mix(
					textureGrad(albedo_layers, vec3(uv, float(layer)), dx, dy).rgb,
					textureGrad(albedo_layers, vec3(uv * 0.25 + 0.37, float(layer)), dx * 0.25, dy * 0.25).rgb, coarse);
			vec3 surface = mix(
					textureGrad(surface_layers, vec3(uv, float(layer)), dx, dy).rgb,
					textureGrad(surface_layers, vec3(uv * 0.25 + 0.37, float(layer)), dx * 0.25, dy * 0.25).rgb, coarse);
			vec2 slope = surface.rg * 2.0 - 1.0;
			layer_color += albedo * share;
			layer_roughness += surface.b * share;
			if (plane == 0) {
				layer_bump += vec3(0.0, slope.y, slope.x) * share;
			} else if (plane == 1) {
				layer_bump += vec3(slope.x, 0.0, -slope.y) * share;
			} else {
				layer_bump += vec3(slope.x, slope.y, 0.0) * share;
			}
		}
		// Brighter texels win near a border, so materials interlock like real
		// ground instead of cross-fading.
		float luma = dot(layer_color, vec3(0.33));
		weight = pow(weight, 2.0) * (0.15 + luma * 1.6);
		vec3 bare = layer_color * tints[layer];
		color += mix(bare, plant_color * (0.35 + luma * 6.5), living[layer]) * weight;
		bump += layer_bump * weight;
		roughness += layer_roughness * weight;
		total += weight;
	}
	color /= total;
	bump /= total;
	roughness /= total;

	// Two sizes of light and dark patches keep wide views from looking tiled.
	float broad = texture(variation, world_position.xz * 0.0017 + 0.4).r;
	color *= (0.78 + 0.44 * variation_sample.r) * (0.74 + 0.52 * broad);
	color = mix(color, color * vec3(1.10, 1.0, 0.84), variation_sample.g * 0.7);

	// Damp ground along the waterline.
	float damp = 1.0 - smoothstep(0.1, 1.1, world_position.y - sea_level + variation_sample.r * 0.4);
	color *= mix(1.0, 0.55, damp);
	roughness = mix(roughness, 0.35, damp * 0.8);

	ALBEDO = color;
	ROUGHNESS = roughness;
	SPECULAR = 0.4;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(normal + bump * 1.15), 0.0)).xyz);
	// UV.x is how open this point is to the sky. It only dims ambient light, so
	// caves are dark but lamps light them fully.
	AO = mix(0.02, 1.0, UV.x * UV.x);
	AO_LIGHT_AFFECT = 0.0;
}
