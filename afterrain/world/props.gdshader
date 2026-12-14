shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Solid props write a depth value for every covered pixel. A cloth laid over
// a seat cannot be sorted behind it by the centres of two large rectangles.
uniform sampler2D atlas:source_color, filter_linear, repeat_disable;
uniform vec4 crop;
uniform vec4 ink:source_color=vec4(1.);
uniform float seed=0.;
uniform int mode=0;
uniform float flip=1.;
uniform float strength=1.;
uniform float clock=0.;
void vertex(){
	if(mode==8){
		float k=UV.y*UV.y*strength;
		VERTEX.x+=k*(sin(clock*2.+seed+UV.x*.7)*.048+sin(clock*5.+seed+UV.y*7.)*.019);
		VERTEX.z+=k*(.078+.070*sin(clock*2.6+UV.x*8.1+seed));
		VERTEX.y+=k*.016*cos(clock*3.2+UV.x*5.+seed);
	}else if(mode==15){
		// A trailing vine is fixed at the pot rather than at the bottom
		// leaf. The free tips flex more than the centre.
		float k=strength*min(1.,abs(UV.y-.48)*2.);
		VERTEX.x+=sin(clock*2.14+seed+UV.x*2.6+UV.y*2.)*.039*k;
		VERTEX.z+=sin(clock*2.6+seed+UV.x*6.2)*.032*k;
	}
}
void fragment(){
	vec2 p=vec2(flip<0.?1.-UV.x:UV.x,UV.y);
	vec2 inset=vec2(.55)/vec2(textureSize(atlas,0));
	vec2 uv=clamp(crop.xy+crop.zw*p,crop.xy+inset,crop.xy+crop.zw-inset);
	vec4 sample_tex=texture(atlas,uv);
	if(sample_tex.a<.42)discard;
	vec3 col=sample_tex.rgb*ink.rgb;
	if(mode==8)col*=.953+.087*sin(8.*p.x+clock*1.71+seed+2.1*p.y);
	ALBEDO=col;
}
