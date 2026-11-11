shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec4 leather : source_color = vec4(0.3, 0.23, 0.18, 1.0);
uniform vec4 linen : source_color = vec4(0.55, 0.50, 0.42, 1.0);
uniform int part = 0; // reused Rogue torso, sleeve fallback, trousers/boots, Rogue sleeves/gloves
void fragment() {
	ivec2 cell = ivec2(floor(UV * vec2(8.0, 4.0)));
	vec3 colour = leather.rgb;
	if (part == 0 && cell == ivec2(1, 1)) colour = linen.rgb;
	if (part == 0 && cell == ivec2(3, 0)) colour = vec3(0.10, 0.09, 0.065);
	if (part == 1 && cell == ivec2(3, 0)) colour = linen.rgb;
	if (part == 3 && cell == ivec2(0, 0)) colour = vec3(0.68, 0.57, 0.49);
	float shade = mix(1.04, 0.72, fract(UV.y * 4.0));
	ALBEDO = colour * shade;
	ROUGHNESS = 0.96;
	RIM = 0.35;
}
