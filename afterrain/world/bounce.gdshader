shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D atlas : source_color, filter_linear, repeat_disable;
uniform vec4 uv_cell;
uniform vec2 measure;
uniform vec2 foot;
uniform vec3 tint:source_color = vec3(1.);
uniform float amount=.36;
uniform float clock=0.;
uniform float ripple=1.;
varying vec3 spot;
void vertex(){
	spot=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	// Intersect the camera ray with a virtual upright below the wet floor.
	// Its reflection stays joined to the foot from both sides of the room.
	vec3 eye=INV_VIEW_MATRIX[3].xyz;
	float t=(eye.z-foot.y)/max(.1,eye.z-spot.z);
	vec3 p=eye+t*(spot-eye);
	float k=-p.y/measure.y;
	float key=floor(spot.z*38.);
	float noise=fract(sin(key*7.21)*3580.71);
	float bend=sin(key*.98+clock*1.61+spot.x*3.)*.019+sin(key*.39-clock)*.015;
	vec2 uv=vec2((p.x-foot.x)/measure.x+.5+k*ripple*(bend+(noise-.5)*.11),1.-k);
	if(any(lessThan(uv,vec2(.0)))||any(greaterThan(uv,vec2(1.))))discard;
	vec4 c=texture(atlas,uv_cell.xy+uv*uv_cell.zw);
	ALBEDO=c.rgb*tint;
	ALPHA=c.a*amount*(1.-smoothstep(.02,1.,k))*(.95-ripple*noise*.45);
}
