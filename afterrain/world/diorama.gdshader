shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never, shadows_disabled;

uniform float clock=0.;
uniform float trace=0.;
varying vec4 block;
varying float h;
varying float brightness;

void vertex(){
	block=INSTANCE_CUSTOM;
	float beat=clock*1.61+block.x;
	float rise=.92+.108*sin(beat)+.031*sin(3.85*beat)+trace*.34;
	VERTEX.y=(VERTEX.y+.5)*rise;
	h=VERTEX.y*block.z;
	brightness=.55+.38*max(0.,NORMAL.z)+.45*max(0.,NORMAL.y);
}
void fragment(){
	vec2 uv=UV;
	vec2 corners=min(uv,1.-uv);
	float edges=1.-smoothstep(.0,.069,corners.x);
	float roof=1.-smoothstep(.0,.016,corners.y*block.z);
	float edge=max(roof,edges);
	vec2 cell=vec2(uv.x*4.,h*19.);
	float lit=step(.46,fract(sin(dot(floor(cell),vec2(32.1,71.8))+block.x)*345.7));
	float grille=step(.39,fract(cell.x))*step(.46,fract(cell.y))*lit;
	float scanning=1.-smoothstep(.0,.053,abs(h-mod(clock*.473,1.32)));
	vec3 shade=mix(vec3(.015,.53,.64),vec3(.021,.88,.80),block.y);
	vec3 highlight=mix(vec3(.64,1.,1.),vec3(1.,.72,.38),block.w);
	vec3 color=mix(shade,highlight,edge+.26*grille*(1.-edge));
	ALBEDO=color*brightness+.19*scanning;
	ALPHA=(.37+.28*block.y+.12*grille+.19*edge+.28*scanning)*(.77+.23*brightness);
}