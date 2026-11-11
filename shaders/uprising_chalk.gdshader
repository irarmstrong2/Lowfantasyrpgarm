shader_type spatial;
// The five original solid strokes retain their exact coverage, without their former glow.
uniform vec4 mark_colour : source_color = vec4(0.86,0.84,0.77,1.0);
varying vec2 stroke_point;

void vertex() {
	stroke_point=VERTEX.xy;
}

void fragment() {
	float grain=fract(sin(dot(floor(stroke_point*420.0),vec2(127.1,311.7)))*43758.5453);
	ALBEDO=mark_colour.rgb*(0.86+0.14*grain);
	ROUGHNESS=1.0;
}
