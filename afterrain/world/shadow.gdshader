shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float strength=0.72;
void fragment(){
	float r=length((UV-0.5)*2.);
	ALBEDO=vec3(.002,.005,.014);
	ALPHA=strength*(1.0-smoothstep(.22,1.0,r));
}
