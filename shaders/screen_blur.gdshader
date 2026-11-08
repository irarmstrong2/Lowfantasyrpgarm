shader_type canvas_item;
// The live game behind a menu, blurred and darkened.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float lod = 2.8;
uniform float dim = 0.45;

void fragment() {
	COLOR = vec4(textureLod(screen_texture, SCREEN_UV, lod).rgb * dim, 1.0);
}
