shader_type spatial;
// Teeth, gums and tongue, which sit in the mouth's own shade.

uniform sampler2D picture : source_color, filter_linear_mipmap;

void fragment() {
	ALBEDO = texture(picture, UV).rgb * 0.62;
	ROUGHNESS = 0.18;
	SPECULAR = 0.5;
}
