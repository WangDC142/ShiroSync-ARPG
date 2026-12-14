shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;

uniform float strength = 0.53;

void fragment() {
	float r = length((UV - vec2(0.5)) * 2.0);
	ALBEDO = vec3(0.012, 0.015, 0.027);
	ALPHA = strength * (1.0 - smoothstep(0.1, 0.96, r));
}
