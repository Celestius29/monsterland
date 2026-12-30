shader_type spatial;
// A living eye: fibres in the iris, a dark ring around it, a wet cornea, and a pupil
// that narrows to a slit in some species. UV and UV2.x are the direction from the
// middle of the eyeball, with z straight ahead.

#include "res://assets/shaders/creature.gdshaderinc"

uniform float iris_size = 0.92;

varying vec3 from_middle;

void vertex() {
	from_middle = vec3(UV, UV2.x);
}

void fragment() {
	vec3 d = normalize(from_middle);
	float angle = acos(clamp(d.z, -1.0, 1.0));
	vec2 at = normalize(d.xy + vec2(1e-5)) * angle / iris_size;
	float r = length(at);
	float turn = atan(at.y, at.x);
	float fibres = value_noise(vec3(cos(turn) * 9.0, sin(turn) * 9.0, r * 2.2)) * 0.6 + value_noise(vec3(cos(turn) * 24.0, sin(turn) * 24.0, r * 3.0)) * 0.4;
	vec3 iris = apply_genes(COLOR.rgb);
	vec3 color = iris * (0.45 + 1.15 * fibres) * mix(1.35, 0.55, smoothstep(0.35, 1.0, r));
	color += iris.brg * 0.18 * (1.0 - smoothstep(0.35, 0.62, r));
	color *= 1.0 - smoothstep(0.80, 0.99, r) * 0.88;
	vec3 white = iris * 0.05 + vec3(0.018, 0.012, 0.010);
	color = mix(color, white, smoothstep(0.95, 1.10, r));
	float slit = COLOR.a;
	float pupil = length(at / vec2(0.48 * slit, 0.48 + (1.0 - slit) * 0.20));
	color *= smoothstep(0.90, 1.06, pupil);
	ALBEDO = color;
	ROUGHNESS = 0.04;
	SPECULAR = 0.6;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.02;
	// Light gathers in the iris opposite to where it enters, so eyes stay alive in shade.
	float catchlight = smoothstep(0.966, 0.985, dot(NORMAL, normalize(vec3(0.32, 0.50, 0.80))));
	EMISSION = color * (0.22 + sway.w * 0.8) + vec3(0.55, 0.60, 0.66) * catchlight * 0.8;
}
