shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The existing Quaternius armor uses small FBX coordinates; this material keeps its facets,
// darkens the steel, and carries the same rebel strip as Brenner's existing wardrobe.
uniform bool mail_look = false;
varying vec3 armor_position;

void vertex() {
	armor_position = VERTEX * 100.0;
}

void fragment() {
	vec3 steel = mail_look ? vec3(0.075, 0.073, 0.067) : vec3(0.065, 0.063, 0.057);
	if (mail_look) {
		// Fine alternating links are subtle at the raid camera but break up the plain plate.
		vec2 p = armor_position.xz * vec2(24.0, 28.0);
		vec2 cell = fract(p + vec2(0.5 * mod(floor(p.y), 2.0), 0.0)) - vec2(0.5);
		float link = 1.0 - smoothstep(0.035, 0.12, abs(length(cell * vec2(1.0, 0.75)) - 0.30));
		steel *= mix(0.88, 1.12, link);
	}
	if (armor_position.y < 0.0 && abs(armor_position.z - (0.04 - 0.5 * armor_position.x)) < 0.04) {
		steel = vec3(0.075, 0.018, 0.014);
	}
	ALBEDO = steel;
	METALLIC = 0.18;
	ROUGHNESS = 0.90;
}
