shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_draw_always;

// Each corner of the surface knows which way the water runs (COLOR.rg), how open it is
// (COLOR.b), how deep (COLOR.a, in eighths of a metre times 64) and its colour (CUSTOM0,
// with how far one can see through it).

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D ripples : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Cells with bright edges: foam when seen on top, sunlight when cast on the bed.
uniform sampler2D lace : filter_linear_mipmap, repeat_enable;
uniform bool is_distant = false;
uniform float max_sight = 12.0;
instance uniform vec4 distant_tint = vec4(0.08, 0.22, 0.2, 0.3);
global uniform vec3 near_area;
// Steps taken through the picture to find what is mirrored. Zero mirrors only the sky.
global uniform int reflection_steps;
// Where something has touched the water: place, age in seconds and strength.
global uniform vec4 water_touch_0;
global uniform vec4 water_touch_1;
global uniform vec4 water_touch_2;
global uniform vec4 water_touch_3;
global uniform vec4 water_touch_4;
global uniform vec4 water_touch_5;
global uniform vec4 water_touch_6;
global uniform vec4 water_touch_7;
// How much sun there is to be thrown on the bed.
global uniform float daylight;

const float TOUCH_LIFE = 3.2;

varying vec3 world_position;
varying vec4 water;
varying vec4 tint;
varying vec2 swell;

// Height and slope of long waves. They die out towards the shore.
vec3 find_swell(vec2 at, float openness, float deepness) {
	vec3 sum = vec3(0.0);
	vec2 ways[4] = vec2[](vec2(0.88, 0.47), vec2(0.35, 0.94), vec2(-0.60, 0.80), vec2(0.99, -0.12));
	vec4 lengths = vec4(0.42, 0.63, 0.95, 0.27);
	vec4 heights = vec4(0.070, 0.045, 0.024, 0.085);
	float size = openness * smoothstep(0.05, 0.6, deepness) + 0.05 * deepness;
	for (int i = 0; i < 4; i++) {
		float angle = dot(ways[i], at) * lengths[i] + TIME * sqrt(9.8 * lengths[i]) * 0.55;
		sum.x += sin(angle) * heights[i] * size;
		sum.yz += ways[i] * cos(angle) * heights[i] * lengths[i] * size;
	}
	return sum;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	water = is_distant ? vec4(0.0, 0.0, 0.6, 1.0) : vec4(COLOR.rg * 2.0 - 1.0, COLOR.ba);
	tint = is_distant ? distant_tint : CUSTOM0;
	// The colours were chosen by eye, and light adds up in another scale.
	tint.rgb = pow(tint.rgb, vec3(2.2));
	vec3 wave = find_swell(world_position.xz, water.b, water.a);
	swell = wave.yz;
	if (!is_distant) {
		VERTEX.y += wave.x;
		world_position.y += wave.x;
	}
}

float scene_distance(vec2 uv, mat4 inverse_projection) {
	vec4 position = inverse_projection * vec4(uv * 2.0 - 1.0, textureLod(depth, uv, 0.0).r, 1.0);
	return -position.z / position.w;
}

// Follows the mirrored view ray through the depth picture. Alpha says how certain
// the hit is, and fades near the edges of the screen.
vec4 find_reflection(vec3 from, vec3 normal, mat4 projection, mat4 inverse_projection, float dither) {
	vec3 ray = reflect(normalize(from), normal);
	if (ray.z > 0.35) {
		return vec4(0.0);
	}
	float travelled = 0.25;
	float stride = 0.5;
	for (int i = 0; i < reflection_steps; i++) {
		travelled += stride * (i == 0 ? dither : 1.0);
		stride *= 1.24;
		vec3 at = from + ray * travelled;
		vec4 clip = projection * vec4(at, 1.0);
		vec2 uv = clip.xy / clip.w * 0.5 + 0.5;
		if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0 || at.z > -0.05) {
			return vec4(0.0);
		}
		float raw = textureLod(depth, uv, 0.0).r;
		if (raw <= 0.0) {
			continue;
		}
		float behind = -at.z - scene_distance(uv, inverse_projection);
		if (behind > 0.0 && behind < stride * 1.6 + 0.4) {
			vec2 edge = smoothstep(vec2(0.0), vec2(0.12), uv) * smoothstep(vec2(0.0), vec2(0.12), 1.0 - uv);
			return vec4(textureLod(screen, uv, 1.0).rgb, edge.x * edge.y);
		}
	}
	return vec4(0.0);
}

// A ring that runs outwards from where the water was touched. Returns its slope.
vec2 find_ring(vec2 at, vec4 touch) {
	float age = touch.z;
	vec2 away = at - touch.xy;
	float distance_to = length(away);
	float front = 0.15 + age * 1.15;
	if (age >= TOUCH_LIFE || distance_to > front + 0.5) {
		return vec2(0.0);
	}
	float behind = front - distance_to;
	float fade = 1.0 - age / TOUCH_LIFE;
	float shape = exp(-behind * behind * 5.0 / (0.35 + age)) * smoothstep(-0.5, 0.0, behind);
	return away / max(distance_to, 0.05) * sin(behind * 13.0) * shape * fade * fade * touch.w;
}

// The surface is drawn along with the current. Two copies take turns, so that neither
// is stretched for long.
vec3 find_ripples(vec2 at, vec2 drift, float turn, float shift) {
	vec2 moved = at - drift * (turn - 0.5) * 2.2;
	return texture(ripples, moved * 0.095 + shift).rgb * 2.0 - 1.0 + (texture(ripples, moved * 0.27 - shift).rgb * 2.0 - 1.0) * 0.62;
}

void fragment() {
	if (is_distant && distance(world_position.xz, near_area.xy) < near_area.z) {
		discard;
	}
	vec2 at = world_position.xz;
	float speed = length(water.xy);
	vec2 drift = water.xy * 1.5 + vec2(0.16, 0.10);
	float turn = fract(TIME * 0.38);
	float other = fract(turn + 0.5);
	float share = abs(turn * 2.0 - 1.0);
	vec3 small = mix(find_ripples(at, drift, turn, 0.0), find_ripples(at, drift, other, 0.37), share);
	vec3 large = texture(ripples, at * 0.017 + TIME * vec2(-0.004, 0.006)).rgb * 2.0 - 1.0;
	// Ripples cannot be told apart far away, where they would only make the surface pale.
	float calm = 1.0 / (1.0 + length(VERTEX) * 0.018);
	float strength = mix(0.075, 0.13, max(water.b, speed));
	vec2 slope = (small.xy + large.xy * 0.8) * strength * calm + swell * 0.9;
	vec2 rings = vec2(0.0);
	if (!is_distant && length(VERTEX) < 40.0) {
		rings += find_ring(at, water_touch_0) + find_ring(at, water_touch_1) + find_ring(at, water_touch_2) + find_ring(at, water_touch_3);
		rings += find_ring(at, water_touch_4) + find_ring(at, water_touch_5) + find_ring(at, water_touch_6) + find_ring(at, water_touch_7);
	}
	slope += rings * 0.42;
	vec3 normal = normalize(vec3(-slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(FRONT_FACING ? normal : -normal, 0.0)).xyz);

	float surface_distance = -VERTEX.z;
	vec2 bent = SCREEN_UV + slope * 0.16 / max(surface_distance * 0.25, 1.0);
	float behind = scene_distance(bent, INV_PROJECTION_MATRIX);
	if (behind < surface_distance) {
		// The bent ray hit something in front of the water, so look straight through.
		bent = SCREEN_UV;
		behind = scene_distance(bent, INV_PROJECTION_MATRIX);
	}
	float thickness = max(behind - surface_distance, 0.0);
	vec3 look = (INV_VIEW_MATRIX * vec4(normalize(VERTEX), 0.0)).xyz;
	vec3 bed = CAMERA_POSITION_WORLD + (world_position - CAMERA_POSITION_WORLD) * (behind / max(surface_distance, 0.01));
	float deepness = max(world_position.y - bed.y, 0.0);
	float clarity = tint.a * max_sight * mix(1.0, 1.6, water.b);
	float murk = 1.0 - exp(-thickness / clarity);
	vec3 shallow = tint.rgb;
	vec3 deep = mix(shallow * 0.24, vec3(0.008, 0.045, 0.075), water.b * 0.7);
	vec3 seen = textureLod(screen, bent, murk * 2.0).rgb;
	// Red goes first, so the bed turns green and then blue before it is lost.
	seen *= exp(-deepness * vec3(0.42, 0.10, 0.07) * 3.0 / clarity);
	vec3 body = mix(shallow, deep, 1.0 - exp(-thickness / (clarity * 2.0)));

	// Sunlight gathered by the ripples dances on the bed.
	float sunlit = daylight * smoothstep(0.02, 0.5, deepness) * exp(-deepness * 0.55) * smoothstep(26.0, 6.0, surface_distance);
	if (sunlit > 0.01 && FRONT_FACING) {
		vec2 cast = bed.xz * 0.23 + slope * 0.4;
		float web = min(texture(lace, cast + TIME * vec2(0.021, 0.013)).r, texture(lace, cast * 1.27 - TIME * vec2(0.017, 0.024)).r);
		seen *= 1.0 + pow(web, 2.0) * 2.6 * sunlit - 0.14 * sunlit;
	}

	// Foam: thin lines that wash in and out where it is shallow, streaks on fast water,
	// and caps on open water.
	float web = texture(lace, at * 0.32 - drift * TIME * 0.05 + small.xy * 0.05).r * 0.65 + texture(lace, at * 0.85 - drift * TIME * 0.11).r * 0.5;
	float wash = sin(TIME * mix(1.1, 0.7, water.b) + large.x * 5.0 + at.x * 0.11 + at.y * 0.07) * 0.5 + 0.5;
	float reach = mix(0.07, 0.42, water.b) * (0.45 + 0.75 * wash) + speed * 0.10;
	float edge = 1.0 - smoothstep(0.0, reach, deepness);
	float foam = smoothstep(0.62, 1.05, web + edge * 0.5) * edge * 0.8;
	float rushing = speed * smoothstep(1.7, 0.4, deepness);
	foam += smoothstep(0.78, 1.15, web + rushing * 0.42) * rushing * 0.38;
	foam += smoothstep(0.95, 1.2, web + length(swell) * 6.0 * water.b) * water.b * 0.30;
	foam += smoothstep(0.35, 0.9, length(rings)) * web * 0.16;
	foam = clamp(foam, 0.0, 0.85) * smoothstep(90.0, 45.0, surface_distance);
	// Right at the edge the sheet thins out instead of ending in a line.
	float film = smoothstep(0.0, 0.06, deepness);

	if (FRONT_FACING) {
		ALBEDO = (body * murk * (1.0 - foam) + vec3(0.62, 0.66, 0.66) * foam) * film;
		EMISSION = seen * mix(1.0, (1.0 - murk) * (1.0 - foam), film);
		// Waves that stand against the light glow a little.
		EMISSION += body * max(dot(normal.xz, look.xz), 0.0) * water.b * 0.10 * daylight;
		ROUGHNESS = mix(0.045, 0.7, foam);
		SPECULAR = 0.5 * film;
		if (reflection_steps > 0) {
			vec3 mirror = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x * 0.6, 1.0, -slope.y * 0.6)), 0.0)).xyz);
			float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
			RADIANCE = find_reflection(VERTEX, mirror, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, 0.4 + dither * 0.6);
			RADIANCE.a *= film;
		}
	} else {
		// From below, the world above is seen only through a round window overhead.
		float upright = clamp(dot(look, normalize(vec3(slope.x, 1.0, slope.y))), 0.0, 1.0);
		float window = smoothstep(0.60, 0.74, upright);
		vec3 above = textureLod(screen, SCREEN_UV + slope * 0.35, 1.0).rgb;
		ALBEDO = vec3(0.0);
		EMISSION = mix(shallow * (0.10 + 0.55 * daylight), above * vec3(0.72, 0.95, 0.95), window) + web * edge * 0.05;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	}
	METALLIC = 0.0;
}
