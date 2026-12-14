shader_type spatial;
render_mode cull_disabled, blend_mix, shadows_disabled;

uniform float patch = 1.0;

void fragment() {
	vec2 point = (UV - vec2(0.5)) * 2.0;
	float angle = atan(point.y, point.x);
	float dist = length(point);
	float edge = 0.73 + sin(angle * 5.0 + patch) * 0.10 + cos(angle * 8.0 + patch * 0.63) * 0.075;
	float reflection = 0.04 * sin(point.x * 20.0 + point.y * 3.0 + TIME * 0.42);
	ALBEDO = vec3(0.043, 0.084, 0.10) + vec3(reflection * 0.33, reflection * 0.5, reflection);
	ROUGHNESS = 0.19;
	SPECULAR = 0.72;
	ALPHA = 0.64 * (1.0 - smoothstep(edge - 0.07, edge, dist));
}
