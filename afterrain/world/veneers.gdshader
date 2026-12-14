shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D surface_map : source_color, filter_linear, repeat_disable;
void fragment(){
	vec4 texel=texture(surface_map, UV);
	ALBEDO=texel.rgb*COLOR.rgb;
}
