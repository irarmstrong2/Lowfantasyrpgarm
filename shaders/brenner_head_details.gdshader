shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D stock_texture : source_color, filter_linear_mipmap;
uniform sampler2D bind_positions : filter_nearest;
varying vec3 bind_position;
uniform vec4 stock_tint : source_color = vec4(1.0);
uniform vec4 hair_colour : source_color = vec4(0.30,0.285,0.25,1.0);
uniform vec4 temple_colour : source_color = vec4(0.45,0.44,0.40,1.0);
uniform float stock_roughness = 0.85;
uniform float stock_metallic = 0.0;
uniform float stock_specular = 0.5;
uniform float stock_rim = 0.5;
uniform float stock_rim_tint = 0.35;

void vertex() {
	bind_position = texelFetch(bind_positions,ivec2(VERTEX_ID,0),0).rgb;
}

void fragment() {
	vec3 original = texture(stock_texture,UV).rgb*stock_tint.rgb;
	vec3 colour = original;
	ivec2 cell = ivec2(floor(UV*vec2(8.0,4.0)));
	bool hair = cell.x==1 && cell.y==0;
	bool skin = cell.x==0 && cell.y==0;
	if (hair) {
		float temple = smoothstep(0.34,0.48,abs(bind_position.x))*(1.0-smoothstep(1.83,1.99,bind_position.y));
		float palette_shade = mix(1.08,0.70,fract(UV.y*4.0));
		colour = mix(hair_colour.rgb,temple_colour.rgb,temple*0.70)*palette_shade;
	}
	// Bind-pose coordinates keep a thin, irregular healed cut on the original face in motion.
	// Restrict it to the outer brow and cheek: the mouth and eyes keep their original texture.
	if ((skin || hair) && bind_position.z>0.24 && bind_position.y>1.40 && bind_position.y<1.84) {
		float t = (bind_position.y-1.40)/0.44;
		float centre = 0.26+0.024*sin(t*4.4)-0.02*t;
		float width = (0.014+0.007*(0.5+0.5*sin(bind_position.y*57.0)))*pow(sin(t*3.14159),0.40);
		float distance = abs(bind_position.x-centre);
		float healed = 1.0-smoothstep(width*0.32,width,distance);
		healed *= smoothstep(0.24,0.31,bind_position.z);
		vec3 pale_scar = skin ? original*vec3(1.28,1.22,1.14)+vec3(0.035,0.025,0.012) : vec3(0.30,0.21,0.15);
		colour = mix(colour,pale_scar,healed*0.88);
	}
	ALBEDO = colour;
	METALLIC = stock_metallic;
	SPECULAR = stock_specular;
	ROUGHNESS = stock_roughness;
	RIM = stock_rim;
	RIM_TINT = stock_rim_tint;
}
