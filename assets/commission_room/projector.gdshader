shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;

uniform float intensity = 1.0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float radius = length(p);
	float angle = atan(p.y, p.x) - TIME * 0.50;
	float fine_ring = 1.0 - smoothstep(0.006, 0.023, abs(radius - 0.84));
	float moving_arc = smoothstep(-0.12, 0.1, cos(angle * 3.0));
	float inner_ring = 1.0 - smoothstep(0.006, 0.022, abs(radius - 0.62));
	float ticks = 1.0 - smoothstep(0.008, 0.044, abs(radius - 0.91));
	ticks *= smoothstep(0.73, 0.87, cos(angle * 28.0));
	float scan = 1.0 - smoothstep(0.022, 0.073, abs(p.y - (fract(TIME * 0.23) * 1.6 - 0.8)));
	float field = (scan * 0.10 + 0.055) * (1.0 - smoothstep(0.55, 0.85, radius));
	ALBEDO = vec3(0.16, 0.91, 0.88);
	ALPHA = intensity * (fine_ring * (0.14 + moving_arc * 0.51) + inner_ring * 0.32 + ticks * 0.54 + field);
}
