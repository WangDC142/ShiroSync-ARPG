shader_type spatial;
render_mode diffuse_burley;

varying vec2 floor_position;

void vertex() {
	floor_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 tile_uv = floor_position / vec2(2.15, 1.38);
	tile_uv.x += mod(floor(tile_uv.y), 2.0) * 0.5;
	vec2 tile = floor(tile_uv);
	vec2 edge = 0.5 - abs(fract(tile_uv) - vec2(0.5));
	float seam = 1.0 - smoothstep(0.003, 0.012, min(edge.x, edge.y));
	float variation = fract(sin(dot(tile, vec2(83.13, 27.58))) * 723.61);
	vec2 grain_cell = floor(floor_position * 105.0);
	float grain = fract(sin(dot(grain_cell, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 enamel = vec3(0.097, 0.118, 0.149) * (0.85 + 0.24 * variation);
	enamel *= 0.96 + grain * 0.08;
	ALBEDO = mix(enamel, enamel * 0.60, seam);
	ROUGHNESS = 0.68 + seam * 0.17;
	SPECULAR = 0.29;
}
