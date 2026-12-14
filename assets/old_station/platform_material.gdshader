shader_type spatial;

uniform vec3 tile_color : source_color = vec3(0.37, 0.45, 0.45);
uniform vec2 tile_size = vec2(1.35, 1.06);
uniform bool vertical = false;
varying vec3 surface_position;

float hash(vec2 seed) {
	return fract(sin(dot(seed, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 point) {
	vec2 base = floor(point);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(hash(base), hash(base + vec2(1.0, 0.0)), f.x),
		mix(hash(base + vec2(0.0, 1.0)), hash(base + vec2(1.0)), f.x), f.y);
}

void vertex() {
	surface_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 point = vertical ? surface_position.xy : surface_position.xz;
	vec2 tile = point / tile_size;
	vec2 edge = 0.5 - abs(fract(tile) - vec2(0.5));
	float seam = 1.0 - smoothstep(0.007, 0.018, min(edge.x, edge.y));
	float stain = noise(point * vec2(1.3, 0.77)) * 0.52 + noise(point * 5.0) * 0.48;
	float texture_grain = hash(floor(point * 54.0));
	float panel = hash(floor(tile));
	vec3 glaze = tile_color * (0.47 + 0.27 * stain + 0.105 * panel + 0.078 * texture_grain);
	ALBEDO = mix(glaze, glaze * 0.58, seam);
	ROUGHNESS = mix(0.82, 0.39, smoothstep(0.47, 0.82, stain));
	SPECULAR = 0.36;
}
