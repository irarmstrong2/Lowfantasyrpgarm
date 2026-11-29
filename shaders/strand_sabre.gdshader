shader_type spatial;
varying float blade_height;
void vertex() { blade_height = VERTEX.y; }
void fragment() {
	ALBEDO = blade_height > 0.25 ? vec3(0.48, 0.53, 0.54) : vec3(0.22, 0.17, 0.11);
	METALLIC = blade_height > 0.25 ? 0.65 : 0.1;
	ROUGHNESS = 0.63;
}
