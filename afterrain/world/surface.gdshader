shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D panorama : source_color, filter_linear, repeat_disable;
uniform vec2 portion = vec2(0.,1.);
uniform float age=0.0;
uniform bool masking=false;
uniform sampler2D doorways : filter_nearest, repeat_disable;
uniform int surface_kind=0;
uniform int scene=0;
uniform bool wet=false;
uniform vec3 tint : source_color = vec3(1.);
uniform vec4 express=vec4(0.);
uniform vec2 aperture=vec2(0.);
varying vec3 world_position;
void vertex(){
	world_position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
uniform vec2 grid=vec2(1400.,570.);
float hash(vec2 p){
	return fract(sin(dot(p,vec2(12.989,78.233)))*4375.5453);
}
float panel(vec2 p,vec4 region){
	vec2 m=smoothstep(region.xy,region.xy+vec2(.003),p)*(1.-smoothstep(region.zw-.003,region.zw,p));
	return m.x*m.y;
}
void fragment(){
	vec2 uv=UV;
	if (surface_kind==1) {
		// Compensate for the real depth of the deck. The painted perspective
		// is distributed smoothly between the rear wall and camera.
		uv.y=uv.y/(2.58-1.58*uv.y);
	}
	uv.y=mix(portion.x,portion.y,uv.y);
	if(surface_kind==1){
		// The first few rows of the old elevation contain flattened feet.
		// Begin on clean pavement and return to the original UVs gradually.
		float deck_trim=(scene==3?.0091:(scene==4?.009:(scene==1||scene==2||scene==7?.0063:0.)));
		if(scene==7){
			// Use one continuous plane of clean boards beyond the old stool
			// feet. Local UV patches would introduce steps in the sunlight.
			deck_trim=.034;
		}
		uv.y+=deck_trim*(1.-smoothstep(.0,scene==7?.122:.055,uv.y-portion.x));
	}
	if (masking && texture(doorways,uv).r>.5) discard;
	vec2 pt=uv;
	float time=age;
	float ripple=0.;
	if(surface_kind==1 && wet){
		float line=floor(uv.y*540.);
		uv.x+=sin(time*2.8+line*.66)*.00056*sin(line*2.+.34*time);
		uv.y+=cos(time*3.+uv.x*48.+line*.3)*.00054;
		vec2 p=uv*vec2(27.,24.);
		vec2 cell=floor(p);
		float seed=hash(cell);
		float phase=fract(time*.72+seed*13.);
		float d=length(fract(p)-vec2(.2+.6*seed,.24+.42*hash(cell+3.7)));
		ripple=(1.-smoothstep(.006,.026,abs(d-phase*.34)))*(1.-phase)*step(.36,seed);
	}
	// Animating machinery belongs to the far wall, distinct from the solid deck.
	if(scene==5){
		vec2 center=uv.x<.56?vec2(.2734,.519):vec2(.802,.52);
		vec2 pp=(uv-center)*vec2(2.445,1.);
		float r=length(pp);
		if (r<.141 && r>.032){
			float a=time*(uv.x<.56?-.74:.64);
			uv=center+mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*pp/vec2(2.445,1.);
		}
		float plume=panel(pt,vec4(.588,.648,.666,.99));
		uv.y+=.005*plume*sin(uv.y*85.-time*14.+uv.x*217.);
	}
	uv=(floor(uv*grid)+0.5)/grid;
	vec3 col=texture(panorama,uv).rgb*tint;
	if(surface_kind==0){
		float window=0.;
		float flicker=.98+.024*sin(time*1.2)+.017*sin(time*6.);
		if(scene==1) {
			window=panel(pt,vec4(.275,.183,.738,.53));
			col+=vec3(.19,.85,1.)*panel(pt,vec4(.606,.425,.654,.502))*(.038+.033*sin(time*8.));
			col+=vec3(1.,.08,.01)*panel(pt,vec4(.585,.185,.606,.23))*pow(max(0.,sin(time*2.2)),12.)*.4;
		}
		if(scene==2){
			window=panel(pt,vec4(.298,.087,.72,.501));
			float table=panel(pt,vec4(.444,.404,.607,.54));
			col+=vec3(.04,.7,.65)*table*pow(max(0.,cos(90.*pt.y-time*3.7)),16.)*.16;
		}
		if(scene==3){
			float sign_flicker=1.-step(.975,sin(time*1.11)*cos(time*.47))*.22;
			col*=mix(1.,flicker*sign_flicker,panel(pt,vec4(.257,.2,.37,.42)));
		}
		if(scene==4){
			float ad=panel(pt,vec4(.202,.31,.467,.514));
			col+=vec3(.12,.29,.45)*ad*pow(max(0.,cos(pt.y*30.+time*2.5)),40.);
			col*=1.-ad*(.06+.065*sin(floor(uv.y*520.)*3.14));
		}
		if(scene==8){
			float material=panel(pt,vec4(.0,.56,1.,.612));
			col+=vec3(1.,.18,.07)*material*max(0.,col.r-col.b)*pow(max(0.,sin(time*3.)),6.)*.64;
		}
		if(scene==7){
			float stripe=panel(pt,vec4(.455,.12,.725,.52));
			col+=vec3(1.0,.78,.32)*stripe*.11*pow(max(0.,sin(time*.38)),3.);
			float line=panel(pt,vec4(.787,.445,.85,.508));
			col+=vec3(1.,.56,.05)*line*.1*(.94+sin(time*7.25));
		}
		if(scene==6){
			float k=panel(pt,vec4(.385,.075,.613,.649));
			col+=vec3(.34,.025,.51)*k*(.05+.046*sin(time*2.1)+.026*sin(time*5.1));
		}
		if(window>.0){
			float drop=hash(vec2(floor(pt.x*640.),3.8));
			float streak=fract(pt.y*3.1-time*(.4+drop)+drop*43.);
			col+=window*step(.85,drop)*.095*vec3(.3,.74,.85)*smoothstep(.95,.997,streak);
		}
	}
	if(surface_kind==1){
		if (express.z>.0) {
			float z=world_position.z;
			float x=world_position.x-express.w*z*.18;
			float gate=smoothstep(aperture.x-.27,aperture.x+.36,x)*(1.-smoothstep(aperture.y-.36,aperture.y+.27,x));
			float pos=express.w*(express.x-x);
			float body=smoothstep(-.26,.34,pos)*(1.-smoothstep(express.y-.19,express.y+.51,pos));
			float reflection=fract(pos/express.z);
			float windows=smoothstep(.08,.15,reflection)*(1.-smoothstep(.84,.94,reflection));
			windows*=.37+.63*smoothstep(.16,.55,abs(sin(reflection*15.71)));
			float lamp=1.-smoothstep(.06,1.64+.18*z,abs(pos));
			float falloff=gate*(1.-smoothstep(1.06,7.1,z));
			float grain=.78+.22*hash(floor(world_position.xz*vec2(27.,63.)));
			col*=1.-falloff*body*(scene==7?.21:.113);
			col+=vec3(1.,.66,.29)*falloff*grain*(.059*windows*body+.161*lamp*lamp);
		}
		col+=vec3(.15,.31,.4)*ripple*.42;
		col*=1.-smoothstep(.54,1.,UV.y)*.5;
	}
	ALBEDO=col;
}
