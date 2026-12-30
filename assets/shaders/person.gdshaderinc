// Shared by everything a person is made of.

// Which garments are worn, as bits. Every point knows which garments cover it.
uniform ivec4 worn = ivec4(0);

float covered(vec4 cover) {
	ivec4 bits = ivec4(round(cover * 255.0)) & worn;
	return float((bits.x | bits.y | bits.z | bits.w) != 0);
}
