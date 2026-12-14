shader_type canvas_item;
render_mode unshaded;
instance uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	// Blend across a texel edge only when the output pixel straddles it.
	vec2 source = UV / TEXTURE_PIXEL_SIZE;
	vec2 footprint = max(fwidth(source), vec2(0.0001));
	vec2 edge = floor(source + 0.5);
	vec2 blend = clamp((source - edge) / footprint, vec2(-0.5), vec2(0.5));
	COLOR = texture(TEXTURE, (edge + blend) * TEXTURE_PIXEL_SIZE);
	COLOR.a *= opacity;
}
