shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_prepass_alpha;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tailoring : source_color, filter_linear_mipmap, repeat_disable;
uniform float opacity=1.;
uniform vec4 rim : source_color = vec4(.0);
uniform vec4 borrowed : source_color = vec4(0.,0.,0.,0.);
uniform vec4 pulse: source_color = vec4(1.,1.,1.,0.);
uniform vec3 tint: source_color = vec3(1.);
uniform bool reflection=false;
uniform float seconds=0.;
varying float above;
void vertex() {
	above=VERTEX.y;
	if (reflection){
		VERTEX=vec3(VERTEX.x+.015*sin(seconds*4.3+floor(VERTEX.y*46.)*2.18),.005,VERTEX.y*1.31+VERTEX.z);
	}
}
void fragment() {
	bool garment=UV.x>1.5;
	vec2 at=garment ? UV-vec2(2.,0.) : UV;
	vec4 tex=garment ? texture(tailoring,at) : texture(atlas,at);
	if (tex.a<.14) discard;
	vec3 shade=tex.rgb*COLOR.rgb*tint;
	if (rim.a>.0 && !reflection){
		vec2 dim=vec2(garment ? textureSize(tailoring,0) : textureSize(atlas,0));
		vec2 d=at-vec2(4.6,3.7)/dim;
		float hit=garment ? texture(tailoring,d).a : texture(atlas,d).a;
		float edge=clamp(tex.a-hit,0.,1.);
		shade+=rim.rgb*(.021+.39*edge)*rim.a;
	}
	if (!reflection && borrowed.a>.0){
		vec2 p=at+vec2(-1.41,-.67)/vec2(garment ? textureSize(tailoring,0) : textureSize(atlas,0));
		float edge=garment ? texture(tailoring,p).a : texture(atlas,p).a;
		shade+=borrowed.rgb*borrowed.a*((1.-edge)*.97+.03+shade*.32)*(.66+clamp(above*.2,.0,.49));
	}
	shade=mix(shade,pulse.rgb,pulse.a);
	float a=tex.a*opacity*COLOR.a;
	if (reflection){
		shade*=vec3(.57,.76,.86);
		a*=.31*pow(max(0.,1.-above*.48),1.86)*(.70+.27*sin(floor(above*35.)*1.84+seconds));
	}
	ALBEDO=shade;
	ALPHA=a;
}
