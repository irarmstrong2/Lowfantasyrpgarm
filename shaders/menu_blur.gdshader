shader_type canvas_item;
// Soft blur for game renders behind menus.

uniform float radius = 3.0;

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * radius;
	vec4 sum = vec4(0.0);
	float weight = 0.0;
	for (int x = -3; x <= 3; x++) {
		for (int y = -3; y <= 3; y++) {
			float w = 1.0 / (1.0 + float(x * x + y * y));
			sum += texture(TEXTURE, UV + vec2(float(x), float(y)) * px) * w;
			weight += w;
		}
	}
	COLOR = sum / weight * COLOR;
}
