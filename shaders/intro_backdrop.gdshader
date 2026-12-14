shader_type canvas_item;
// Soft, dimmed version of the title art that fills the screen behind the
// sharp, fully visible picture (so tall phone screens never crop the logo).
uniform sampler2D art : source_color, filter_linear_mipmap, repeat_disable;
uniform float blur_level : hint_range(0.0, 8.0) = 4.5;
uniform float dim : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	COLOR = vec4(textureLod(art, UV, blur_level).rgb * dim, 1.0);
}
