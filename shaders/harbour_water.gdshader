shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// World-space phases continue across separately batched tiles and the distant sea.
uniform vec4 water_colour : source_color = vec4(0.2, 0.32, 0.34, 1.0);
uniform vec3 water_sheen : source_color = vec3(0.035, 0.07, 0.08);
uniform float water_metallic : hint_range(0.0, 1.0) = 0.25;
uniform float water_roughness : hint_range(0.0, 1.0) = 0.08;
uniform float ripple_strength : hint_range(0.0, 0.15) = 0.045;
varying vec2 water_world_xz;

void vertex() {
 water_world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
 float a = dot(water_world_xz, vec2(0.72, 0.31)) + TIME * 0.34;
 float b = dot(water_world_xz, vec2(-0.28, 1.04)) - TIME * 0.23;
 float ripple = sin(a) * 0.65 + sin(b) * 0.35;
 // Change reflected direction gently; do not move the water geometry or its edge.
 vec2 slope = vec2(cos(a) * 0.72 - cos(b) * 0.28, cos(a) * 0.31 + cos(b) * 1.04) * ripple_strength;
 NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
 NORMAL_MAP_DEPTH = 0.5;
 ALBEDO = water_colour.rgb * (1.0 + ripple * 0.075);
 METALLIC = water_metallic;
 ROUGHNESS = water_roughness;
 EMISSION = water_sheen;
}
