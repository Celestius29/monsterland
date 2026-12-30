shader_type spatial;
// Human skin, with age, stubble, scars, freckles and markings.

#include "res://assets/shaders/person.gdshaderinc"

uniform sampler2D young : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D old : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D young_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D old_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D zones : filter_linear_mipmap;
uniform sampler2D scars : filter_linear_mipmap;
uniform sampler2D markings : filter_linear_mipmap;
uniform float age : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tone = vec3(1.0);
uniform vec3 hair_color : source_color = vec3(0.1, 0.06, 0.04);
uniform float stubble = 0.0;
uniform float scalp = 0.0;
uniform vec3 scar = vec3(0.0);
uniform vec4 marking = vec4(0.0);
uniform vec3 marking_color : source_color = vec3(0.1, 0.2, 0.3);
uniform float freckles = 0.0;
uniform vec3 lip_color : source_color = vec3(0.6, 0.2, 0.2);
uniform float lip_strength = 0.0;

varying float hidden;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Small round spots of many sizes.
float spots(vec2 p) {
	vec2 cell = floor(p);
	float found = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 at = cell + vec2(float(x), float(y));
			vec2 middle = at + vec2(hash(at), hash(at + 7.3));
			float size = 0.12 + 0.26 * hash(at + 3.1);
			found = max(found, (1.0 - smoothstep(size * 0.3, size, distance(p, middle))) * step(0.42, hash(at + 11.7)));
		}
	}
	return found;
}

void vertex() {
	hidden = covered(COLOR);
}

void fragment() {
	if (hidden > 0.98) {
		discard;
	}
	vec3 skin = mix(texture(young, UV).rgb, texture(old, UV).rgb, age) * tone;
	vec4 zone = texture(zones, UV);
	vec3 cut = texture(scars, UV).rgb;
	vec4 ink = texture(markings, UV);
	float light = dot(skin, vec3(0.3, 0.59, 0.11));

	float marks = spots(UV * 330.0) * 0.8 + spots(UV * 210.0) * 0.5;
	skin = mix(skin, skin * vec3(0.72, 0.52, 0.42), clamp(marks, 0.0, 1.0) * freckles * (1.0 - zone.b));
	skin = mix(skin, lip_color * (0.5 + light), lip_strength * zone.b);

	// Short hair: a dark cast broken into fine grains.
	float grain = 0.55 + 0.45 * hash(floor(UV * 2600.0));
	float growth = clamp(max(zone.r * stubble, zone.g * scalp), 0.0, 1.0);
	skin = mix(skin, hair_color * (0.35 + 0.65 * grain) + skin * 0.12, growth * (0.45 + 0.4 * grain));

	float torn = clamp(dot(cut, scar), 0.0, 1.0);
	skin = mix(skin, skin * vec3(1.12, 0.82, 0.78) + vec3(0.02), torn * 0.8);
	float painted = clamp(dot(ink, marking), 0.0, 1.0);
	skin = mix(skin, marking_color * (0.55 + 0.6 * light), painted * (0.72 + 0.2 * grain));

	ALBEDO = skin;
	vec3 fine = mix(texture(young_normal, UV).rgb, texture(old_normal, UV).rgb, age);
	NORMAL_MAP = fine;
	NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = mix(0.50, 0.32, zone.b) + 0.12 * growth - 0.06 * torn + 0.1 * painted;
	SPECULAR = 0.42;
	SSS_STRENGTH = 0.22 * (1.0 - growth * 0.7);
}
