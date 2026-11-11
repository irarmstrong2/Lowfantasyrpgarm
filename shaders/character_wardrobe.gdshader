shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

// Re-dye the existing KayKit palette cells. The original mesh, UVs and rig stay intact.
uniform int family = 0; // Knight, Rogue, Mage, Barbarian
uniform int part = 0; // body, head, cape, weapon, shield, arm, leg, helmet
uniform float age = 0.0;
uniform vec4 cloth : source_color = vec4(0.3, 0.35, 0.33, 1.0);
uniform vec4 steel : source_color = vec4(0.35, 0.37, 0.38, 1.0);
uniform vec4 leather : source_color = vec4(0.3, 0.24, 0.18, 1.0);
uniform vec4 trim : source_color = vec4(0.55, 0.5, 0.38, 1.0);
uniform vec4 linen : source_color = vec4(0.65, 0.61, 0.52, 1.0);
uniform vec4 skin : source_color = vec4(0.7, 0.58, 0.48, 1.0);
uniform vec4 hair : source_color = vec4(0.27, 0.23, 0.18, 1.0);
uniform bool scar_enabled = false;
uniform bool sash_enabled = false;
uniform int armor_stage = 0;
uniform bool castoff_cloth = false;
uniform vec4 sash_colour : source_color = vec4(0.58, 0.35, 0.30, 1.0);
varying vec3 model_position;

void vertex() {
	model_position = VERTEX;
}

void fragment() {
	ivec2 cell = ivec2(clamp(floor(UV * vec2(8.0, 4.0)), vec2(0.0), vec2(7.0, 3.0)));
	int x = cell.x;
	int y = cell.y;
	vec3 dye = cloth.rgb;
	float metal = 0.0;
	if (part == 1) {
		if (y == 0 && x == 0) { dye = skin.rgb * mix(vec3(1.0), vec3(0.52, 0.57, 0.57), COLOR.g * age); }
		else if (y == 0 && x == 1) { dye = mix(hair.rgb, linen.rgb * 0.68, COLOR.b * age * 0.55); }
		else if (y == 0 && x == 2) { dye = vec3(0.018, 0.016, 0.014); }
		else { dye = cloth.rgb; }
	} else if (part == 2) {
		dye = cloth.rgb;
	} else if (part == 3 || part == 4) {
		if (y == 1 && (x == 3 || (family == 1 && x == 2))) { dye = steel.rgb; metal = 0.45; }
		else if (y == 2 && x == 2) { dye = trim.rgb; metal = 0.3; }
		else if (part == 4 && (x == 6 || x == 4)) { dye = cloth.rgb; }
		else { dye = leather.rgb; }
	} else if (family == 0) {
		if (y == 0 && x == 3) {
			dye = part == 0 ? cloth.rgb : steel.rgb;
			metal = part == 0 ? 0.0 : 0.3;
		} else if (y == 0 && x == 7) { dye = steel.rgb * 0.68; metal = 0.25; }
		else if (y == 0 && x == 6) { dye = leather.rgb; }
		else if (y == 1 && x == 7) { dye = leather.rgb * 0.6; }
		else if (y == 1 && x == 1) { dye = linen.rgb; }
		else if (y == 1 && x == 2) { dye = cloth.rgb * 0.6; }
		else if (part == 7) { dye = steel.rgb; metal = 0.3; }
	} else if (family == 1) {
		if (y == 2 && x == 5) { dye = linen.rgb; }
		else if (y == 0 && (x == 3 || x == 5 || x == 6)) { dye = leather.rgb; }
		else if (y == 1 && x == 1) { dye = trim.rgb; }
		else if (y == 1 && x == 7) { dye = leather.rgb * 0.6; }
		else if (part == 6) { dye = leather.rgb; }
		else if (y == 0 && x == 0) { dye = skin.rgb; }
	} else if (family == 2) {
		if (y == 0 && x == 3) { dye = linen.rgb; }
		else if (y == 0 && x == 4) { dye = skin.rgb; }
		else if (y == 0 && x == 5) { dye = leather.rgb; }
		else if (y == 2 && x == 2) { dye = trim.rgb; }
		else if ((y == 1 && x == 7) || part == 6) { dye = leather.rgb * 0.65; }
	} else if (family == 3) {
		if (y == 0 && x == 6) { dye = part == 5 ? skin.rgb : cloth.rgb; }
		else if (y == 0 && x == 3) { dye = steel.rgb; metal = 0.25; }
		else if (y == 2 && x == 7) { dye = linen.rgb; }
		else if ((y == 1 && x == 2) || part == 6) { dye = leather.rgb; }
	}
	// Wear belongs to the actual cloth surface, never an offset overlay.
	if (castoff_cloth && family == 0 && part == 0) {
		if (y == 0 && x == 3) {
			float uneven = 0.06 * sin(model_position.x * 31.0 + model_position.y * 17.0);
			float hem = 1.0 - smoothstep(0.46, 0.72 + uneven, model_position.y);
			vec2 stain_at = (model_position.xy - vec2(0.16,0.88)) / vec2(0.17,0.24);
			float stain = 1.0 - smoothstep(0.45,1.0,length(stain_at)+uneven);
			dye *= 1.0 - (armor_stage == 0 ? 0.34 : 0.18) * max(hem, stain);
			// A sewn patch on the shoulder/chest, with irregular edges in the fabric itself.
			vec2 patch_at = abs(model_position.xy - vec2(-0.21,1.12));
			if (model_position.z > 0.18 && patch_at.x < 0.11 + uneven*0.12 && patch_at.y < 0.10) {
				dye = linen.rgb * 0.74;
				if ((patch_at.x > 0.085 || patch_at.y > 0.077) && sin((model_position.x+model_position.y)*170.0)>0.20) dye *= 0.57;
			}
		} else if (y == 0 && x == 6) {
			float crack = step(0.92, sin(model_position.x*79.0 + model_position.y*23.0));
			dye *= 1.0 - 0.35*crack;
		}
	}
	// Defaced plate is dyed onto the existing shaped torso, keeping its fitted silhouette.
	if (armor_stage >= 3 && part == 0 && abs(model_position.z) > 0.24
			&& model_position.y > 0.72 && model_position.y < 1.20 && abs(model_position.x) < 0.32) {
		dye = steel.rgb * (model_position.x < 0.0 ? 0.86 : 1.04);
		metal = 0.25;
	}
	// Face coordinates are carried by the mesh, so these details follow the head in motion.
	if (scar_enabled && part == 1 && y == 0 && x == 0 && COLOR.r > 0.76) {
		vec2 scar_at = vec2((UV2.x + 0.24 - 0.18 * (UV2.y - 1.52)) / 0.042,
			(UV2.y - 1.52) / 0.065);
		float edge = length(scar_at) + 0.13 * sin(UV2.y * 75.0 + UV2.x * 28.0);
		float healed = 1.0 - smoothstep(0.40, 1.0, edge);
		dye = mix(dye, skin.rgb * vec3(0.72, 0.67, 0.64), 0.23 * healed);
		vec2 upper_lip = vec2(UV2.x / 0.105, (UV2.y - 1.42) / 0.015);
		vec2 lower_lip = vec2(UV2.x / 0.088, (UV2.y - 1.403) / 0.018);
		float lips = max(1.0 - smoothstep(0.45, 1.0, length(upper_lip)),
			0.55 * (1.0 - smoothstep(0.35, 1.0, length(lower_lip))));
		dye = mix(dye, skin.rgb * vec3(0.48, 0.40, 0.38), 0.42 * lips);
	}
	if (sash_enabled && part == 0 && abs(model_position.z) > 0.24
			&& abs(model_position.y - (0.98 - 0.48 * model_position.x)) < 0.035
			&& abs(model_position.x) < 0.38) {
		dye = sash_colour.rgb;
		metal = 0.0;
	}
	// A narrow continuation of the rebel cloth on the back remains visible from the raid camera.
	if (armor_stage >= 2 && part == 2 && model_position.y < -0.22 && model_position.y > -0.88
			&& abs(model_position.x - (0.12 + 0.13 * model_position.y)) < 0.016 + 0.004 * sin(model_position.y * 47.0)) {
		dye = sash_colour.rgb * 0.65;
		metal = 0.0;
	}
	// Keep the kit's hand-placed light-to-dark swatch shading, with a restrained matte finish.
	float shade = mix(1.08, 0.65, fract(UV.y * 4.0));
	ALBEDO = dye * shade;
	METALLIC = metal;
	ROUGHNESS = metal > 0.0 ? 0.72 : 0.96;
	RIM = 0.5;
	RIM_TINT = 0.35;
}
