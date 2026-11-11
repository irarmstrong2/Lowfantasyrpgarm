shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform bool head = false;
uniform bool skin_visible = false;
uniform int marks = 0;

void fragment() {
	ivec2 cell = ivec2(floor(UV * vec2(8.0, 4.0)));
	vec3 colour = vec3(0.033, 0.035, 0.033);
	if (head) {
		if (cell.y == 0 && cell.x == 0) {
			colour = vec3(0.43, 0.31, 0.23);
			float beard = (1.0 - smoothstep(1.43, 1.54, UV2.y)) * smoothstep(0.62, 0.84, COLOR.r);
			colour *= mix(1.0, 0.68, beard);
			if (marks >= 3) {
				vec2 scar = vec2((UV2.x + 0.27 - 0.2 * (UV2.y - 1.57)) / 0.016, (UV2.y - 1.57) / 0.09);
				colour = mix(colour, colour * vec3(1.1, 0.95, 0.9), (1.0 - smoothstep(0.4, 1.0, length(scar))) * 0.5 * smoothstep(0.65, 0.83, COLOR.r));
			}
		} else if (cell.y == 0 && cell.x == 1) { colour = vec3(0.10, 0.075, 0.052); }
		else if (cell.y == 0 && cell.x == 2) { colour = vec3(0.015, 0.013, 0.01); }
	} else {
		if (skin_visible && cell.y == 0 && cell.x == 4) { colour = vec3(0.43, 0.31, 0.23); }
		else if ((cell.y == 0 && cell.x == 5) || (cell.y == 1 && cell.x == 7)) { colour = vec3(0.075, 0.052, 0.035); }
		else if (cell.y == 2 && cell.x == 2) { colour = vec3(0.09, 0.085, 0.07); }
	}
	ALBEDO = colour * mix(1.05, 0.72, fract(UV.y * 4.0));
	ROUGHNESS = 0.96;
}
