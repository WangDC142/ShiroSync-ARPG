shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 centered = (UV - vec2(0.5, 0.46)) * vec2(1.05, 1.22);
	float radius = length(centered);
	vec3 scene = texture(TEXTURE, UV).rgb;
	float edge = smoothstep(0.31, 0.74, radius);
	COLOR = vec4(scene * (1.0 - edge * 0.19), 1.0);
}
