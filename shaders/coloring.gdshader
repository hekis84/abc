shader_type canvas_item;
// Ritbok: TEXTURE är etikettkartan (ytans nummer i R + G*256), palette ger färgen per yta,
// lines_tex läggs ovanpå som svarta konturer.
uniform sampler2D palette : filter_nearest;
uniform sampler2D lines_tex : filter_linear;

void fragment() {
	vec4 lab = texture(TEXTURE, UV);
	int id = int(lab.r * 255.0 + 0.5) + int(lab.g * 255.0 + 0.5) * 256;
	vec4 fill = texelFetch(palette, ivec2(id % 64, id / 64), 0);
	vec4 ln = texture(lines_tex, UV);
	COLOR = vec4(mix(fill.rgb, ln.rgb, ln.a), 1.0);
}
