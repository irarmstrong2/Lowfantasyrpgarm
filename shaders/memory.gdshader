shader_type canvas_item;
// The look of a memory (frame 10): the world as the teller remembers it. Warm and sepia,
// lifted a little out of the night, soft toward the edges, darker in the corners, with grain.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float warmth : hint_range(0.0, 1.0) = 0.72;
uniform float lift : hint_range(0.0, 1.0) = 0.3;
uniform float edge_blur : hint_range(0.0, 6.0) = 2.6;
uniform float vignette : hint_range(0.0, 1.0) = 0.55;
uniform float grain : hint_range(0.0, 0.2) = 0.045;

void fragment() {
	vec2 from_centre = (SCREEN_UV - 0.5) * vec2(1.5, 1.0);
	float r = length(from_centre);
	float edge = smoothstep(0.32, 0.8, r);
	vec3 colour = textureLod(screen_texture, SCREEN_UV, edge * edge_blur).rgb;
	// Lift the night out of the shadows without washing out what the light already reaches: the
	// darks come up, and the brights roll off before they turn white.
	colour += lift * 0.1 * (1.0 - smoothstep(vec3(0.0), vec3(0.5), colour));
	colour *= 1.0 + lift * 0.3;
	colour /= 1.0 + max(colour - 0.72, vec3(0.0)) * 0.9;
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	vec3 sepia = vec3(grey * 1.12, grey * 0.92, grey * 0.66) + vec3(0.035, 0.022, 0.0);
	colour = mix(colour, sepia, warmth);
	colour *= mix(1.0, 1.0 - vignette, smoothstep(0.38, 0.95, r));
	float noise = fract(sin(dot(SCREEN_UV * (fract(TIME) + 1.0), vec2(12.9898, 78.233))) * 43758.5453);
	colour += (noise - 0.5) * grain;
	COLOR = vec4(colour, 1.0);
}
