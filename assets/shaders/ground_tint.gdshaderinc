// The colour of living ground at the four corners of the chunk or tile it is on.
instance uniform vec4 tint_00 : source_color = vec4(0.30, 0.42, 0.10, 1.0);
instance uniform vec4 tint_10 : source_color = vec4(0.30, 0.42, 0.10, 1.0);
instance uniform vec4 tint_01 : source_color = vec4(0.30, 0.42, 0.10, 1.0);
instance uniform vec4 tint_11 : source_color = vec4(0.30, 0.42, 0.10, 1.0);

vec3 ground_tint(vec2 share) {
	return mix(mix(tint_00, tint_10, share.x), mix(tint_01, tint_11, share.x), share.y).rgb;
}
