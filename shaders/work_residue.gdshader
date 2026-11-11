shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
uniform vec4 residue : source_color = vec4(0.12,0.10,0.07,0.7);
uniform bool blood_pool = false;
float hash21(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float smooth_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(cell),hash21(cell+vec2(1.0,0.0)),f.x),
		mix(hash21(cell+vec2(0.0,1.0)),hash21(cell+vec2(1.0,1.0)),f.x),f.y);
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	float coarse = hash21(floor(UV*13.0));
	float fine = hash21(floor(UV*90.0));
	float edge = 1.0-smoothstep(0.30,0.93,length(p)+coarse*0.14);
	ALBEDO = residue.rgb*(0.7+fine*0.3);
	ALPHA = residue.a*edge*(0.45+coarse*0.45+fine*0.1);
	if (blood_pool) {
		// A continuous irregular pool; the old dry-residue grid disappears at this scale.
		float wobble = (smooth_noise(p*3.5+vec2(3.1,7.7))-0.5)*0.22;
		float pool = 1.0-smoothstep(0.64,0.88,length(p)+wobble);
		ALBEDO = residue.rgb*(0.82+smooth_noise(p*8.0)*0.18);
		ALPHA = residue.a*pool*(0.90+smooth_noise(p*5.0)*0.10);
	}
	ROUGHNESS = 0.98;
}
