shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_prepass_alpha;
uniform sampler2D sheet: source_color, filter_linear, repeat_disable;
uniform vec4 crop = vec4(0.,0.,1.,1.);
uniform bool mirrored = false;
uniform vec3 light_tint : source_color = vec3(1.);
uniform vec3 rim_tint : source_color = vec3(0.18,0.81,0.98);
uniform vec4 borrowed : source_color = vec4(0.,0.,0.,0.);
uniform vec4 pulse : source_color = vec4(1.,1.,1.,0.);
uniform float pixel_grid = 0.;
uniform float opacity = 1.;
uniform bool reflection = false;
uniform float seconds = 0.;
uniform float baseline = 1.;

void fragment(){
	vec2 p=UV;
	if (reflection) {
		p.y = (1.-p.y)*baseline;
		p.x += 0.005*sin(seconds*4.+floor(p.y*80.)*2.3)*(1.3-p.y);
	}
	if (mirrored) p.x = 1. - p.x;
	vec2 dims = vec2(textureSize(sheet,0))*crop.zw;
	vec2 pixel = 1.0 / dims;
	if (pixel_grid>0.) {
		vec2 grid=vec2(pixel_grid*dims.x/dims.y,pixel_grid);
		p=(floor(p*grid)+0.5)/grid;
	}
	p=clamp(p,pixel*0.52,vec2(1.)-pixel*0.52);
	vec2 image_uv=crop.xy+crop.zw*p;
	vec4 tex=texture(sheet,image_uv);
	if (tex.a<0.08) { discard; }
	vec3 col=tex.rgb*light_tint;
	float edge=texture(sheet,image_uv+vec2(-1.20,-0.33)/vec2(textureSize(sheet,0))).a;
	vec3 key=mix(rim_tint,borrowed.rgb,min(1.,borrowed.a*3.2));
	col+=key*(1.-edge)*(.16+borrowed.a*.83)*(1.-p.y*.55);
	col+=borrowed.a*borrowed.rgb*(.036+.29*col)*(1.-.36*p.y);
	col=mix(col,pulse.rgb,pulse.a);
	if (reflection){
		col*=vec3(.57,.76,.86);
		tex.a*=.33*pow(1.-UV.y,1.8)*(.68+.32*sin(floor(UV.y*64.)*1.8+seconds));
	}
	ALBEDO=col;
	ALPHA=tex.a*opacity;
}
