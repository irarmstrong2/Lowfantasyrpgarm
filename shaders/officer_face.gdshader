shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec4 skin : source_color = vec4(0.65, 0.51, 0.40, 1.0);
uniform vec4 hair : source_color = vec4(0.20, 0.18, 0.15, 1.0);
uniform int hair_style = 0; // cropped, knot, braid, bob, receding, bald
uniform float beard = 0.0;
uniform float scar = 0.0;

void fragment() {
	ivec2 cell = ivec2(floor(UV * vec2(8.0, 4.0)));
	vec3 colour = skin.rgb;
	if (cell.x == 1) {
		colour = hair.rgb;
		if (COLOR.g > 0.5) {
			float exposed = 0.0;
			if (hair_style == 4) {
				exposed = smoothstep(1.86, 2.02, UV2.y) * (1.0 - smoothstep(0.25, 0.43, abs(UV2.x)));
			} else if (hair_style == 5) {
				exposed = max(smoothstep(1.80, 1.94, UV2.y), smoothstep(0.1, 0.7, COLOR.r));
			}
			colour = mix(colour, skin.rgb * 0.94, exposed);
		}
	} else if (cell.x == 2) {
		colour = vec3(0.035, 0.029, 0.025);
	} else {
		float front = smoothstep(0.70, 0.89, COLOR.r);
		float jaw = (1.0 - smoothstep(1.43, 1.56, UV2.y)) * front;
		colour = mix(colour, mix(skin.rgb * 0.64, hair.rgb, 0.55), jaw * beard);
		// A soft, irregular healed patch rather than a drawn slash.
		vec2 wound = vec2((UV2.x + 0.29 - 0.24 * (UV2.y - 1.55)) / 0.043, (UV2.y - 1.55) / 0.095);
		float healed = 1.0 - smoothstep(0.25, 1.0, length(wound) + 0.14 * sin(UV2.y * 82.0));
		colour = mix(colour, skin.rgb * vec3(0.91, 0.79, 0.73), healed * front * scar);
	}
	// Let the sculpted skin planes take the light; the kit's bright lip swatch read as a smile.
	float shade = cell.x == 0 ? 0.94 : mix(1.06, 0.78, fract(UV.y * 4.0));
	ALBEDO = colour * shade;
	ROUGHNESS = 0.96;
	RIM = 0.3;
}
