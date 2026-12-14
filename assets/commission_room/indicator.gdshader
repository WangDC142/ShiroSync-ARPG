shader_type spatial;
render_mode unshaded;

uniform float phase = 0.0;

void fragment() {
	float pulse = smoothstep(-0.55, 0.93, sin(TIME * 4.3 + phase));
	ALBEDO = vec3(0.055, 0.66, 0.65) * (0.36 + pulse * 0.64);
}
