shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
uniform vec4 residue : source_color = vec4(0.12,0.10,0.07,0.7);
float hash21(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void fragment() {
	vec2 p = UV*2.0-1.0;
	float coarse = hash21(floor(UV*13.0));
	float fine = hash21(floor(UV*90.0));
	float edge = 1.0-smoothstep(0.30,0.93,length(p)+coarse*0.14);
	ALBEDO = residue.rgb*(0.7+fine*0.3);
	ALPHA = residue.a*edge*(0.45+coarse*0.45+fine*0.1);
	ROUGHNESS = 0.98;
}
