shader_type fog;
// Ground mist (scenes/night_environment.tscn): low banks that drift slowly across the ground with
// clear stretches between them, thinning with height, rather than one even sheet over everything.
// The weather (scripts/fx/weather.gd) thickens it on wet nights through `density` and `clear`.

uniform float density : hint_range(0.0, 1.0) = 0.05;
uniform vec4 albedo : source_color = vec4(0.5, 0.52, 0.58, 1.0);
uniform float height_falloff = 1.6;            // how fast it thins going up, per metre
uniform float bank_size = 9.0;                 // metres across a bank
uniform float clear : hint_range(0.0, 1.0) = 0.5;  // 0 an even sheet; higher, more open ground
uniform vec3 drift = vec3(0.35, 0.0, 0.12);    // metres per second

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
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

void fog() {
	vec3 p = (WORLD_POSITION - drift * TIME) / bank_size;
	float banks = noise(p) * 0.6 + noise(p * 2.3 + vec3(5.2, 1.3, 8.7)) * 0.3 + noise(p * 5.1) * 0.1;
	float amount = smoothstep(clear - 0.12, clear + 0.22, banks);
	float height = exp(-max(WORLD_POSITION.y, 0.0) * height_falloff);
	float top = 1.0 - smoothstep(0.82, 1.0, UVW.y);
	DENSITY = density * amount * height * top * 1.7;
	ALBEDO = albedo.rgb;
}
