shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.24, 0.27);
uniform bool beam = false;

void fragment() {
	float edge_dist = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float edge = 1.0 - smoothstep(0.016, 0.036, edge_dist);
	float tip = smoothstep(0.01, 0.58, UV.x);
	float band = 0.52 + 0.48 * sin(UV.x * 27.0 - TIME * 17.0);
	ALBEDO = tint;
	ALPHA = beam ? (0.40 + 0.57 * band) * tip : (0.18 + 0.48 * edge) * (0.44 + tip * 0.56);
}
