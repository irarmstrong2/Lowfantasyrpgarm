shader_type spatial;
// The grim surface pass for level geometry (scripts/fx/grim_surfaces.gd): the kit piece's own
// colour, plus big soft mottling, fine grit, soot creeping up walls from the floor line, and damp
// patches on floors that darken and catch the firelight. All from noise in world space, so no
// two tiles look alike and nothing is loaded from disk.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_offset = vec3(0.0);
uniform float base_roughness : hint_range(0.0, 1.0) = 0.9;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;

uniform float mottle : hint_range(0.0, 1.0) = 0.26;       // big soft light and dark patches
uniform float mottle_scale = 0.32;                         // patches per metre
uniform float grit : hint_range(0.0, 1.0) = 0.14;          // fine variation
uniform float soot : hint_range(0.0, 1.0) = 0.5;           // darkening up the walls from the floor
uniform float soot_height = 1.1;                           // how far it reaches, in metres
uniform float damp : hint_range(0.0, 1.0) = 0.6;           // floors: darker, glossier patches
uniform float damp_cover : hint_range(0.0, 1.0) = 0.56;    // higher means drier floors

varying vec3 world_position;
varying vec3 world_normal;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float value_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
		f.z);
}

float fbm(vec3 p) {
	float total = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 4; i++) {
		total += amplitude * value_noise(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		amplitude *= 0.5;
	}
	return total;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = UV * uv_scale.xy + uv_offset.xy;
	vec3 colour = texture(albedo_texture, uv).rgb * albedo_color.rgb;
	float big = fbm(world_position * mottle_scale);
	float fine = fbm(world_position * 3.1);
	colour *= 1.0 + (big - 0.47) * 2.0 * mottle;
	colour *= 1.0 - grit * 0.5 + fine * grit;

	// Soot and grime creeping up the walls from the floor line, ragged along the top.
	float wall = 1.0 - smoothstep(0.35, 0.8, abs(world_normal.y));
	float reach = soot_height * (0.55 + big * 0.9);
	float creep = 1.0 - smoothstep(0.0, reach, world_position.y);
	colour = mix(colour, colour * vec3(0.42, 0.38, 0.35), creep * wall * soot);

	// Damp on the floors: darker patches with a wet sheen that catches the fires.
	float floor_up = smoothstep(0.75, 0.95, world_normal.y);
	float wet = smoothstep(damp_cover, damp_cover + 0.08, big * 0.8 + fine * 0.35) * floor_up * damp;
	colour *= 1.0 - wet * 0.2;

	ALBEDO = colour;
	ROUGHNESS = mix(base_roughness, 0.18, wet);
	METALLIC = metallic;
	SPECULAR = mix(0.4, 0.65, wet);
}
