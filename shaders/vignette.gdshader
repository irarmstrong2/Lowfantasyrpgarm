shader_type canvas_item;
// Red screen-edge vignette for taking damage; intensity is driven by hud.gd.

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.45, 0.0, 0.0, 1.0);

void fragment() {
	vec2 centered = (UV - 0.5) * vec2(1.6, 1.0);
	float edge = smoothstep(0.35, 0.95, length(centered));
	COLOR = vec4(tint.rgb, edge * intensity);
}
