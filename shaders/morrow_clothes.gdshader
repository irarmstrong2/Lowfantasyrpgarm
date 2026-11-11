shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform bool head = false;
uniform bool skin_visible = false;
uniform bool torn_coat = false;
uniform int marks = 0;
varying vec3 model_position;

void vertex() {
	model_position = VERTEX;
}

void fragment() {
	ivec2 cell = ivec2(floor(UV * vec2(8.0, 4.0)));
	vec3 colour = vec3(0.033, 0.035, 0.033);
	if (head) {
		if (cell.y == 0 && cell.x == 0) {
			colour = vec3(0.43, 0.31, 0.23);
			float beard = (1.0 - smoothstep(1.43, 1.54, UV2.y)) * smoothstep(0.62, 0.84, COLOR.r);
			colour *= mix(1.0, 0.68, beard);
			if (marks >= 3) {
				// A healed, uneven cheek cut in the face material itself, not a second surface.
				float cut_x = UV2.x + 0.29 - 0.26 * (UV2.y - 1.49) + 0.009*sin(UV2.y*55.0);
				vec2 scar = vec2(cut_x / 0.043, (UV2.y - 1.49) / 0.14);
				float healed = (1.0 - smoothstep(0.45, 1.0, length(scar))) * smoothstep(0.65,0.83,COLOR.r);
				colour = mix(colour, vec3(0.30,0.12,0.085), healed*0.72);
				float ridge = (1.0-smoothstep(0.008,0.015,abs(cut_x))) * (1.0-smoothstep(0.07,0.125,abs(UV2.y-1.49)));
				colour = mix(colour,vec3(0.55,0.38,0.27),ridge*healed*0.8);
			}
		} else if (cell.y == 0 && cell.x == 1) { colour = vec3(0.10, 0.075, 0.052); }
		else if (cell.y == 0 && cell.x == 2) { colour = vec3(0.015, 0.013, 0.01); }
	} else {
		if (skin_visible && cell.y == 0 && cell.x == 4) { colour = vec3(0.43, 0.31, 0.23); }
		else if ((cell.y == 0 && cell.x == 5) || (cell.y == 1 && cell.x == 7)) { colour = vec3(0.075, 0.052, 0.035); }
		else if (cell.y == 2 && cell.x == 2) { colour = vec3(0.09, 0.085, 0.07); }
	}
	// The underlying civilian skirt must be cut too; otherwise it fills the torn coat tails.
	if (torn_coat && model_position.x < -0.02) {
		float cut = 0.50 + 0.48*abs(model_position.x) + 0.023*sin(model_position.x*55.0);
		if (model_position.y < cut) { discard; }
	}
	ALBEDO = colour * mix(1.05, 0.72, fract(UV.y * 4.0));
	ROUGHNESS = 0.96;
}
