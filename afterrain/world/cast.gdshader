shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D skin : source_color, filter_linear, repeat_disable;
uniform sampler2D tailoring : source_color, filter_linear, repeat_disable;
uniform vec4 crop = vec4(0., 0., 1., 1.);
uniform bool mirrored=false;
uniform vec2 ray=vec2(-.42,.9);
uniform vec2 limits=vec2(-86.,86.);
uniform vec3 ink : source_color = vec3(.043,.06,.106);
uniform float opacity=.38;
uniform float sole=0.;
uniform float flight=0.;
varying float height;
varying float offset;

void vertex(){
	height=VERTEX.y+sole;
	// Cast on the floor in the light's local direction. The source for a
	// jointed actor is its animated mesh, including the airborne foot.
	float along=max(.0,height+flight);
	VERTEX=vec3(VERTEX.x+along*ray.x,.014,along*ray.y+VERTEX.z*.23);
	offset=VERTEX.x;
}
float alpha_at(vec2 pos){
	return pos.x>1.5 ? texture(tailoring,pos-vec2(2.,0.)).a : texture(skin,pos).a;
}
void fragment(){
	if (height<-.006 || offset<limits.x || offset>limits.y) discard;
	vec2 pos=UV;
	if (mirrored) pos.x=1.-pos.x;
	vec2 uv=crop.xy+pos*crop.zw;
	float blur=(.52+max(0.,height)*1.56+flight*1.8);
	vec2 delta=vec2(blur)/vec2(textureSize(skin,0));
	float mask=alpha_at(uv)*.44;
	mask+=(alpha_at(uv+delta)+alpha_at(uv-delta))*.14;
	delta.x=-delta.x;
	mask+=(alpha_at(uv+delta)+alpha_at(uv-delta))*.14;
	if(mask<.045)discard;
	ALBEDO=ink;
	ALPHA=mask*opacity*(1.-smoothstep(.13,3.34,height+flight)*.87);
}
