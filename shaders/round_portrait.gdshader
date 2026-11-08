shader_type canvas_item;
// Round portrait with an iron ring, for medallions and people lists.

uniform float ring = 0.035;
uniform vec4 ring_color : source_color = vec4(0.43, 0.36, 0.28, 1.0);

void fragment() {
	float d = length(UV - 0.5);
	if (d > 0.5) {
		discard;
	}
	vec4 picture = texture(TEXTURE, UV);
	COLOR = d > 0.5 - ring ? ring_color : picture;
}
