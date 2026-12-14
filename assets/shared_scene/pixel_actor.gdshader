shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D frame_sheet : source_color, filter_nearest, repeat_disable;
uniform vec4 frame_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 fabric_tint = vec3(1.0);
uniform vec3 actor_tint = vec3(1.0);
uniform bool use_relief = false;
uniform bool cabinet = false;
uniform bool awakened = false;
varying vec4 draw_tint;

void vertex() {
	draw_tint = COLOR;
}

void fragment() {
	vec4 pixel = texture(frame_sheet, UV);
	if (pixel.a < 0.40) {
		discard;
	}
	vec3 source = OUTPUT_IS_SRGB ? pixel.rgb : pow(pixel.rgb, vec3(1.0 / 2.2));
	vec2 local_uv = (UV - frame_rect.xy) / frame_rect.zw;
	if (!use_relief) {
		vec2 pixel_step = 1.0 / vec2(textureSize(frame_sheet, 0));
		float left_edge = texture(frame_sheet, UV - vec2(pixel_step.x, 0.0)).a;
		float right_edge = texture(frame_sheet, UV + vec2(pixel_step.x, 0.0)).a;
		float top_edge = texture(frame_sheet, UV - vec2(0.0, pixel_step.y)).a;
		float bottom_edge = texture(frame_sheet, UV + vec2(0.0, pixel_step.y)).a;
		NORMAL = normalize(NORMAL + TANGENT * (left_edge - right_edge) * 0.26
			+ BINORMAL * (top_edge - bottom_edge - 0.16) * 0.24);
	}
	float value = dot(source, vec3(0.26, 0.58, 0.16));
	vec3 chroma = source - vec3(value);
	float level = floor(value * 11.0 + 0.5) / 11.0;
	float warm = smoothstep(0.04, 0.17, source.r - source.b) * smoothstep(0.31, 0.55, value);
	vec3 cool_shade = mix(vec3(0.038, 0.049, 0.063), vec3(0.046, 0.038, 0.038), warm);
	vec3 cloth = cool_shade + level * vec3(0.80, 0.82, 0.84) + chroma * mix(0.78, 0.96, warm);
	cloth *= mix(fabric_tint, vec3(1.0), warm * 0.8);
	cloth *= mix(1.06, 0.81, smoothstep(0.23, 0.97, local_uv.y));
	vec3 emission = vec3(0.0);
	if (cabinet) {
		float screen = smoothstep(0.14, 0.28, min(source.g, source.b) - source.r)
			* smoothstep(0.45, 0.72, value);
		float pink = smoothstep(0.17, 0.38, source.r - source.g)
			* smoothstep(0.02, 0.19, source.b - source.g) * smoothstep(0.25, 0.46, value);
		float joint = smoothstep(0.11, 0.29, source.r - max(source.g, source.b))
			* smoothstep(0.23, 0.51, source.r);
		vec3 neon_cyan = vec3(0.32, 0.81, 0.78);
		vec3 neon_rose = awakened ? vec3(0.86, 0.26, 0.33) : vec3(0.76, 0.38, 0.53);
		vec3 heated_joint = vec3(0.82, 0.30, 0.24);
		cloth = mix(cloth * vec3(0.82, 0.95, 0.98), neon_cyan, screen * 0.52);
		cloth = mix(cloth, neon_rose, pink * 0.69);
		cloth = mix(cloth, heated_joint, joint * 0.62);
		emission = neon_cyan * screen * 0.22 + neon_rose * pink * 0.19;
		emission += heated_joint * joint * (awakened ? 0.25 : 0.06);
	}
	vec3 final_color = clamp(cloth * draw_tint.rgb * actor_tint, 0.0, 1.0);
	ALBEDO = OUTPUT_IS_SRGB ? final_color : pow(final_color, vec3(2.2));
	vec3 fill = final_color * (cabinet ? 0.045 : 0.105);
	EMISSION = OUTPUT_IS_SRGB ? emission + fill : pow(emission + fill, vec3(2.2));
	ROUGHNESS = 0.93;
	SPECULAR = 0.0;
}
