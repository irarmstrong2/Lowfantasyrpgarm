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

// The town kit paints everything from one flat palette; these turn its colours toward old stone.
uniform float desaturate : hint_range(0.0, 1.0) = 0.0;     // pull the colour toward grey
uniform vec3 recolour : source_color = vec3(1.0);          // then tint it
// Streets: setts drawn on up-facing ground, each stone its own shade, wet dark joints between.
uniform float cobbles : hint_range(0.0, 1.0) = 0.0;
uniform float cobble_size = 0.42;                          // metres across a stone
// Wet weather (scripts/fx/weather.gd through grim_surfaces.gd): floors wet all over with puddles
// in the low places, walls darkened and glossy in streaks.
uniform float rain : hint_range(0.0, 1.0) = 0.0;
// Optional district-specific deposits on walkable ground; zero leaves the shared look unchanged.
uniform vec3 district_deposit : source_color = vec3(1.0);
uniform float district_deposit_strength : hint_range(0.0, 1.0) = 0.0;
uniform int district_wear_kind = 0; // 1 salt, 2 tannery, 3 slaughter yard, 4 dock brine, 5 tallow, 6 dye
// 7 goldsmiths, 8 bourse, 9 gardens, 10 wall, 11 treasury, 12 keep. Defaults leave earlier passes intact.
uniform vec3 district_stone : source_color = vec3(1.0);
uniform vec3 district_plaster : source_color = vec3(1.0);
uniform vec4 district_work_sites[32]; // world x,z,radius,type: 0 work, 1 fire, 2 garden
uniform int district_work_site_count = 0;

varying vec3 world_position;
varying vec3 world_normal;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

vec2 hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

// Stones as cells around jittered points: x is how far into its stone a point is from the joint,
// y is that stone's own random shade.
vec2 setts(vec2 x) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 nearest = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + 0.15 + 0.7 * hash2(n + g) - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				nearest = n + g;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(sqrt(d2) - sqrt(d1), hash2(nearest + 7.31).x);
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
	vec3 source_colour = colour;
	colour = mix(colour, vec3(dot(colour, vec3(0.299, 0.587, 0.114))), desaturate) * recolour;
	float big = fbm(world_position * mottle_scale);
	float fine = fbm(world_position * 3.1);
	colour *= 1.0 + (big - 0.47) * 2.0 * mottle;
	colour *= 1.0 - grit * 0.5 + fine * grit;

	// Setts on the street: only on the ground itself, not the tops of walls or carts.
	float floor_up = smoothstep(0.75, 0.95, world_normal.y);
	float street = cobbles * floor_up * (1.0 - smoothstep(0.15, 0.6, world_position.y));
	float joint = 0.0;
	if (street > 0.0) {
		vec2 stone = setts(world_position.xz / cobble_size);
		joint = (1.0 - smoothstep(0.03, 0.11, stone.x)) * street;
		float crown = smoothstep(0.05, 0.45, stone.x);
		vec3 sett = colour * (0.78 + 0.34 * stone.y) * (0.88 + 0.16 * crown);
		colour = mix(colour, mix(sett, colour * 0.32, joint), street);
	}
	// Soot and grime creeping up the walls from the floor line, ragged along the top.
	float wall = 1.0 - smoothstep(0.35, 0.8, abs(world_normal.y));
	float reach = soot_height * (0.55 + big * 0.9);
	float creep = 1.0 - smoothstep(0.0, reach, world_position.y);
	colour = mix(colour, colour * vec3(0.42, 0.38, 0.35), creep * wall * soot);

	// Deposits have different shapes and surface qualities for each trade. They use world-space
	// noise, so the existing setts, wood and stone remain visible underneath.
	float district_wet = 0.0;
	float finish_roughness = base_roughness;
	if (district_wear_kind > 0) {
		vec2 p = world_position.xz;
		float ground = floor_up * (1.0 - smoothstep(0.12, 0.4, world_position.y));
		float coarse = fbm(vec3(p.x * 0.52, 2.0, p.y * 0.52) + vec3(8.2, 0.0, 5.4));
		float grain = fbm(vec3(p.x * 4.5, 1.0, p.y * 4.5));
		float fleck = smoothstep(0.39, 0.63, coarse * 0.75 + grain * 0.35);
		float strength = district_deposit_strength;
		float work_area = 0.0;
		float fire_area = 0.0;
		float garden_area = 0.0;
		if (ground > 0.0 || district_wear_kind >= 7) {
			for (int i = 0; i < district_work_site_count; i++) {
				vec4 site = district_work_sites[i];
				float area = 1.0 - smoothstep(site.z * 0.35, site.z, distance(p, site.xy));
				work_area = max(work_area, area);
				if (site.w == 1.0) { fire_area = max(fire_area, area); }
				if (site.w == 2.0) { garden_area = max(garden_area, area); }
			}
		}
		if (district_wear_kind == 1) {
			// Chalky salt gathers in broken crusts and settles in the joints.
			float crust = smoothstep(0.42, 0.59, coarse + (grain - 0.4) * 0.32);
			float salt = clamp(crust * (0.35 + work_area * 0.45) + work_area * fleck * 0.25, 0.0, 1.0) * ground;
			colour = mix(colour, district_deposit * (0.70 + grain * 0.55), salt * strength);
			float tide = wall * (1.0 - smoothstep(0.12, 0.9, world_position.y));
			colour = mix(colour, district_deposit * 0.7, tide * fleck * strength * 0.32);
		} else if (district_wear_kind == 2) {
			// Earthy effluent works into the stone and runs down from vat-height walls.
			float runoff = clamp(smoothstep(0.34, 0.57, coarse * 0.8 + grain * 0.3) * 0.7 + work_area * fleck * 0.65, 0.0, 1.0);
			colour = mix(colour, district_deposit * (0.65 + grain * 0.55), runoff * ground * strength * 0.78);
			float streak = fbm(world_position * vec3(2.6, 0.22, 2.6));
			float wall_run = wall * (1.0 - smoothstep(0.6, 2.1, world_position.y)) * smoothstep(0.36, 0.62, streak);
			colour = mix(colour, district_deposit * 0.72, wall_run * strength * 0.55);
			district_wet = runoff * ground * 0.38;
		} else if (district_wear_kind == 3) {
			// Brown-red staining and long worn drag marks, not bright fresh gore.
			float smears = fbm(vec3(p.x * 0.65, 3.0, p.y * 2.6) + vec3(2.0, 0.0, 7.0));
			float stain = clamp(smoothstep(0.35, 0.60, coarse * 0.60 + smears * 0.48) * 0.6 + work_area * fleck * 0.7, 0.0, 1.0);
			colour = mix(colour, district_deposit * (0.52 + grain * 0.55), stain * ground * strength * 0.85);
			float splash = wall * (1.0 - smoothstep(0.3, 1.2, world_position.y)) * fleck;
			colour = mix(colour, district_deposit * 0.55, splash * strength * 0.40);
			district_wet = stain * ground * 0.22;
		} else if (district_wear_kind == 4) {
			// Broad soaked patches follow loading areas; the original plank joints stay intact.
			float soak = smoothstep(0.31, 0.61, coarse + (grain - 0.45) * 0.18);
			float loading = 0.32 + work_area * 0.68;
			colour *= 1.0 - soak * ground * strength * loading * 0.84;
			// A broken, dull drying rim rather than a bright painted outline or fresh puddle.
			float rim = smoothstep(0.31, 0.43, coarse) * (1.0 - smoothstep(0.46, 0.55, coarse));
			vec3 old_salt = vec3(0.22, 0.21, 0.16) * (0.80 + grain * 0.30);
			colour = mix(colour, old_salt, rim * fleck * ground * strength * loading * 0.24);
			// Brackish staining stops below knee height; walls above and all characters retain their look.
			float low = wall * (1.0 - smoothstep(0.12, 0.72 + coarse * 0.40, world_position.y));
			colour = mix(colour, district_deposit * (0.46 + grain * 0.30), low * soak * strength * 0.70);
			district_wet = soak * ground * loading * 0.48;
		} else if (district_wear_kind == 5) {
			// Old tallow is trodden into dark grease, with dull wax islands beside the tubs.
			// Both stop at the work area: the lane and chapel keep their existing finish.
			float grease = smoothstep(0.30, 0.58, coarse + (grain - 0.45) * 0.18);
			float local = work_area * ground * strength;
			colour *= 1.0 - grease * local * 0.62;
			float wax = smoothstep(0.44, 0.48, coarse + (grain - 0.45) * 0.24);
			colour = mix(colour, district_deposit * (0.80 + grain * 0.32), wax * local * 0.88);
			district_wet = grease * local * 0.30;
		} else if (district_wear_kind == 6) {
			// Spilled blue dye stains the timber beside existing vats, with bucket-drag streaks.
			float dragged = fbm(vec3(p.x * 2.4, 4.0, p.y * 0.65));
			float pigment = smoothstep(0.40, 0.48, coarse * 0.72 + dragged * 0.36);
			float local = ground * work_area * strength;
			// Multiply the source as well as tinting: plank grain and joints stay legible.
			vec3 dyed = colour * vec3(0.30, 0.64, 0.82) + district_deposit * 0.32;
			colour = mix(colour, dyed, pigment * local);
			district_wet = pigment * local * 0.24;
		} else if (district_wear_kind >= 7 && district_wear_kind <= 12) {
			// Neutral palette entries are masonry. Brown wood, painted cloth, foliage and gold
			// retain their source colours; no other material or character receives this finish.
			float chroma = max(source_colour.r, max(source_colour.g, source_colour.b)) - min(source_colour.r, min(source_colour.g, source_colour.b));
			float masonry = (1.0 - smoothstep(0.07, 0.22, chroma)) * smoothstep(0.10, 0.30, source_colour.r);
			float raised = smoothstep(0.35, 0.85, world_position.y);
			float chip_noise = value_noise(world_position * 11.0);
			float chips = smoothstep(0.55, 0.72, fine * 0.65 + chip_noise * 0.55);
			vec3 dressed = district_stone * (0.72 + big * 0.46 + fine * 0.15);
			colour = mix(colour, dressed, masonry * strength * 0.72);
			// A surviving waist-height painted band, broken down to pale stone at impact scars.
			float band = smoothstep(0.7, 0.85, world_position.y) * (1.0 - smoothstep(1.65, 1.8, world_position.y));
			float paint = band * wall * masonry * (1.0 - chips * 0.92);
			colour = mix(colour, district_plaster * (0.76 + big * 0.45), paint * 0.65);
			colour = mix(colour, dressed * 1.14, chips * raised * wall * masonry * strength * 0.40);
			// Local soot rises beside actual braziers; boot dirt follows the work furniture.
			float smoke = fire_area * wall * (1.0 - smoothstep(0.7, 3.6, world_position.y));
			colour *= 1.0 - smoke * (0.30 + fleck * 0.35) * strength;
			float traffic = ground * strength * (0.12 + work_area * 0.72);
			float trodden = smoothstep(0.33, 0.59, coarse * 0.85 + grain * 0.25);
			float mud = traffic * trodden;
			colour = mix(colour, district_deposit * (0.60 + grain * 0.55), mud * 0.70);
			finish_roughness = mix(finish_roughness, 0.78, masonry * 0.55);
			if (district_wear_kind == 7) {
				// Ochre assay dust around shops; existing gilt is rubbed dark in chipped islands.
				float gold = smoothstep(0.09, 0.25, source_colour.r - source_colour.b) * smoothstep(0.22, 0.52, source_colour.g);
				colour *= 1.0 - gold * chips * 0.38;
				colour = mix(colour, vec3(0.32, 0.25, 0.14), traffic * fleck * 0.30);
			} else if (district_wear_kind == 8) {
				// Shoes dragged through soot across the dark trading boards, with pale ledger dust.
				float dragged = smoothstep(0.40, 0.58, fbm(vec3(p.x * 2.7, 3.0, p.y * 0.48)));
				colour *= 1.0 - dragged * traffic * 0.38;
				colour = mix(colour, vec3(0.39, 0.37, 0.30), fleck * traffic * 0.18);
			} else if (district_wear_kind == 9) {
				// Moss stays at tree/fountain bases and low stone, never on the tree crowns.
				float low = wall * (1.0 - smoothstep(0.18, 1.15, world_position.y));
				float moss = garden_area * (ground + low * masonry) * smoothstep(0.30, 0.56, coarse + grain * 0.16);
				colour = mix(colour, district_deposit * (0.65 + grain * 0.65), moss * strength * 0.85);
				district_wet = garden_area * ground * (0.30 + trodden * 0.30);
			} else if (district_wear_kind == 11) {
				// Vault lime dust collects around chests; iron-coloured runoff stains the cell bases.
				colour = mix(colour, vec3(0.42, 0.40, 0.34), ground * work_area * fleck * 0.24);
				colour = mix(colour, vec3(0.16, 0.12, 0.08), creep * wall * fleck * strength * 0.30);
			} else {
				// The wall and Keep are billets: broken straw trodden into mud, iron runoff below.
				vec2 straw_cell = floor(p * 3.0);
				vec2 straw_uv = fract(p * 3.0) - (0.2 + hash2(straw_cell) * 0.6);
				vec2 axis = normalize(hash2(straw_cell + 17.0) * 2.0 - 1.0 + vec2(0.001));
				float across = abs(dot(straw_uv, vec2(-axis.y, axis.x)));
				float along = abs(dot(straw_uv, axis));
				float straw = step(0.72, hash2(straw_cell + 31.0).x) * (1.0 - smoothstep(0.012, 0.04, across)) * (1.0 - smoothstep(0.18, 0.34, along));
				colour = mix(colour, vec3(0.38, 0.29, 0.14), straw * traffic * 0.72);
				float iron = wall * creep * smoothstep(0.37, 0.59, grain) * work_area;
				colour = mix(colour, vec3(0.15, 0.105, 0.065), iron * strength * 0.48);
				district_wet = mud * 0.50;
				if (district_wear_kind == 12) {
					colour *= 1.0 - fire_area * fleck * ground * 0.30;
				}
			}
		}
	}

	// Damp on the floors: darker patches with a wet sheen that catches the fires. Water stands in
	// the joints between setts.
	float wet = smoothstep(damp_cover, damp_cover + 0.08, big * 0.8 + fine * 0.35) * floor_up * damp;
	wet = max(wet, district_wet);
	wet = max(wet, joint * 0.35);
	if (rain > 0.0) {
		float puddle = smoothstep(0.5, 0.58, 1.0 - big) * floor_up;
		float streaks = fbm(world_position * vec3(3.0, 0.22, 3.0));
		float running = wall * smoothstep(0.38, 0.62, streaks) * 0.85;
		wet = max(wet, rain * max(floor_up * 0.55, max(puddle * 0.85, running)));
	}
	colour *= 1.0 - wet * 0.2;

	ALBEDO = colour;
	ROUGHNESS = mix(finish_roughness, 0.18, wet);
	METALLIC = metallic;
	SPECULAR = mix(0.4, 0.65, wet);
}
