shader_type spatial;
render_mode cull_disabled;
// Pigment lives on the existing cloth fragments; no overlay geometry or new lighting.
uniform sampler2D source_palette : source_color, filter_linear_mipmap;
uniform vec4 cloth_colour : source_color = vec4(0.2,0.32,0.17,1.0);
uniform vec4 mark_colour : source_color = vec4(0.86,0.84,0.77,1.0);
uniform mat4 mark_from_mesh;
uniform vec4 stroke_rects[5]; // Original rectangle centre.xy and half-size.zw.
uniform float stroke_angles[5];
varying vec2 mark_point;
varying vec3 original_normal;

float grain(vec2 p) {
	return fract(sin(dot(floor(p),vec2(127.1,311.7)))*43758.5453);
}

void vertex() {
	mark_point=(mark_from_mesh*vec4(VERTEX,1.0)).xy;
	original_normal=NORMAL;
}

void fragment() {
	vec3 colour=texture(source_palette,UV).rgb;
	// The existing asset's cloth and metal fittings use separate palette columns.
	if (UV.x>0.5) {
		float pigment=0.0;
		for (int i=0;i<5;i++) {
			vec2 point=mark_point-stroke_rects[i].xy;
			float c=cos(stroke_angles[i]);
			float s=sin(stroke_angles[i]);
			vec2 local=vec2(c*point.x+s*point.y,-s*point.x+c*point.y);
			vec2 edge=abs(local)-stroke_rects[i].zw;
			float distance_to_edge=max(edge.x,edge.y);
			float aa=max(fwidth(distance_to_edge),0.00015);
			pigment=max(pigment,1.0-smoothstep(-aa,0.0,distance_to_edge));
		}
		pigment*=step(0.2,original_normal.z)*(FRONT_FACING ? 1.0 : 0.0);
		colour=mix(cloth_colour.rgb,mark_colour.rgb*(0.90+0.10*grain(mark_point*420.0)),pigment);
	}
	ALBEDO=colour;
	ROUGHNESS=0.98;
}
