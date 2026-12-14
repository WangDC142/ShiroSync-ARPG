shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D surface_tile : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform int finish : hint_enum("Asphalt", "Slabs", "Setts", "Kerb", "Amber paint", "Chalk paint") = 0;
varying vec3 street_pos;

float random_cell(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(.1031, .1030, .0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float field(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(random_cell(cell), random_cell(cell + vec2(1.,0.)), f.x),
	           mix(random_cell(cell + vec2(0.,1.)), random_cell(cell + 1.), f.x), f.y);
}

void vertex() {
	street_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = street_pos.xz;
	vec2 pixel = floor(p * 48.0) / 48.0;
	float footprint = max(fwidth(p.x), fwidth(p.y));
	float close_detail = 1.0 - smoothstep(.025, .10, footprint);
	float stains = field(p * vec2(.44, .71));
	vec3 base = texture(surface_tile, p / 6.0).rgb;
	float sheen = .89;
	if (finish == 0) {
		// Broad, subdued patches survive the shallow street camera.
		float patch = smoothstep(.58, .80, stains);
		base *= .96 + .14 * field(p * .18) - .20 * patch;
		sheen -= .11 * patch;
	} else if (finish == 1 || finish == 2) {
		float grime = smoothstep(.51, .82, stains);
		float curb_distance = min(abs(p.y + .60), abs(p.y - 7.12));
		float edge_dirt = (1.0 - smoothstep(.04, .26, curb_distance)) * (.32 + .68 * grime);
		base *= 1.02 - .13 * grime - .18 * edge_dirt;
		sheen = .90 - .12 * grime;
	} else if (finish == 3) {
		float joint = abs(fract(p.x / 1.20 + .5) - .5) * 1.20;
		float aa = clamp(fwidth(p.x), .003, .12);
		float seam = 1.0 - smoothstep(.012 - aa * .5, .012 + aa * .5, joint);
		float lip = smoothstep(.007, .054, street_pos.y);
		base = vec3(.125, .108, .098) * (.72 + .34 * lip + .17 * stains - .34 * seam);
	} else {
		bool amber = finish == 4;
		vec2 chip_pos = mix(p, pixel, close_detail) * vec2(8., 26.);
		float chips = field(chip_pos) * .57 + field(p * vec2(1.9, 4.)) * .43;
		float threshold = (amber ? .31 : .235) + .075 * stains;
		float cover = mix(.73, smoothstep(threshold - .065, threshold + .085, chips), close_detail);
		// Removed paint reveals the real material below existing marking geometry.
		if (cover < .12) { discard; }
		vec3 pigment = amber ? vec3(.61,.235,.042) : vec3(.49,.45,.38);
		base = mix(base, pigment, cover * (.83 + .12 * stains));
		sheen = .84;
	}
	ALBEDO = base;
	ROUGHNESS = sheen;
	SPECULAR = .22;
}
