shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_prepass_alpha;
uniform sampler2D atlas : source_color, filter_linear, repeat_disable;
uniform vec4 crop=vec4(0.,0.,1.,1.);
uniform vec4 ink: source_color = vec4(1.);
uniform int mode=0;
uniform float clock=0.;
uniform float seed=0.;
uniform float wet=1.;
uniform float appear=1.;
uniform float trim=1.;
uniform float waterline=0.;
uniform float mist=.0;
uniform float flip=1.;
uniform vec2 world_size=vec2(1.);
uniform float strength=1.;
float hash(vec2 p){
	return fract(sin(dot(p,vec2(43.329,73.493)))*11283.7);
}
float circle(vec2 q,float r,float soft){
	return 1.-smoothstep(r-soft,r+soft,length(q));
}
float band(float q, float center, float r){
	return 1.-smoothstep(r,r+.003,abs(q-center));
}
void vertex(){
	if(mode==8){
		float k=UV.y*UV.y;
		VERTEX.x+=k*(sin(clock*2.+seed+UV.x*.7)*.048+sin(clock*5.+seed+UV.y*7.)*.019)*strength;
		VERTEX.z+=k*(.078+.070*sin(clock*2.6+UV.x*8.1+seed))*strength;
		VERTEX.y+=k*.016*cos(clock*3.2+UV.x*5.+seed)*strength;
	}
	if(mode==15){
		VERTEX.x+=sin(clock*2.14+seed+UV.x*2.6+UV.y*2.)*.041*strength*(1.-UV.y);
		VERTEX.z+=sin(clock*2.6+seed+UV.x*6.2)*.032*strength*(1.-UV.y);
	}
}
void fragment(){
	vec2 p=UV;
	if(mode!=25 && mode!=26 && p.y>trim) discard;
	float t=clock;
	vec2 q=2.*p-1.;
	vec2 st=p*world_size;
	vec3 color=ink.rgb;
	float a=ink.a*appear;
	if(mode<=2||mode==8||mode==11||mode==12||mode==14||mode==15||mode==16||mode==18||mode==19||mode==20||mode==23||mode==24){
		if(flip<0.) p.x=1.-p.x;
		if(mode==11){
			vec2 pp=p-.5;
			float angle=t*strength+.2*sin(t*1.74+seed);
			p=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*pp+.5;
			if(length(pp)>.495) discard;
		}
		if(mode==14 && fract(t*.21+seed)>.976){
			p.x+=.012*(hash(vec2(floor(p.y*33.),floor(t*16.)))-.5);
		}
		vec2 dx=vec2(1.)/vec2(textureSize(atlas,0));
		vec2 uv=clamp(crop.xy+crop.zw*p,crop.xy+dx*.55,crop.xy+crop.zw-dx*.55);
		float ripple=.0;
		if(waterline>.0){
			float px=floor(uv.y*743.);
			float n=hash(vec2(floor(uv.x*97.),px+seed));
			float surface=smoothstep(waterline-.002,waterline+.005,uv.y)*(1.-smoothstep(waterline+.047,waterline+.103,uv.y));
			if(waterline<.65) surface*=smoothstep(.311,.452,uv.x)*(1.-smoothstep(.747,.811,uv.x));
			// Only the water reflects moving points. Stationary walls, rooftops
			// and the skyline never drift with the wave.
			float wave=sin(1.52*t+px*14.13+n+uv.x*91.);
			ripple=surface*wave;
			uv.x+=ripple*(.00019+.00084*n);
		}
		vec4 img=texture(atlas,uv);
		if(waterline>.0){
			img.rgb*=1.+ripple*.141;
			img.rgb+=vec3(1.,.82,.64)*.118*pow(abs(ripple),8.);
		}
		if(mist>.0)img.rgb=mix(img.rgb,vec3(.31,.49,.63),mist*(1.-.42*img.r));
		color*=img.rgb;
		a*=img.a;
		if(mode==1||mode==2){
			// Individual blocks breathe at independent rates, with most windows steady.
			vec2 cell=floor(uv*vec2(169.,94.));
			float n=hash(cell+seed);
			float lit=smoothstep(.64,.92,max(img.r,img.g))*step(.42,uv.y);
			float b=step(.88,n)*smoothstep(.71,.95,sin(t*(.31+n*.65)+n*319.));
			if(mode==2) color*=1.-lit*b*.34;
			color+=vec3(.021,.038,.045)*lit*(.18+.18*sin(t*.82+n*34.));
			if(mode==2) color*=.91+.09*sin(t*1.71+seed+uv.x*2.8);
		}
		if(mode==8) color*=.93+.13*sin(8.*p.x+t*1.71+seed+2.1*p.y);
		if(mode==12){
			color*=.86+.12*step(.5,fract(st.y*31.));
			color+=(.047+.063*sin(t*2.3+seed))*vec3(.22,.8,.72);
			color+=vec3(.4,.89,.77)*.19*pow(max(0.,cos(t*2.1-p.y*6.28)),39.);
		}
		if(mode==14){
			color*=.88+.11*step(.5,fract(p.y*79.));
			color*=.82+.24*smoothstep(.2,.93,sin(t+seed));
			color+=vec3(.24,.22,.51)*.33*band(fract(p.x+.18*p.y-t*.171),.5,.018);
		}
		if(mode==16){
			float cut=fract(p.y+.0065*sin(p.x*9.+t*2.+seed));
			color*=.77+.23*smoothstep(.001,.05,fract(cut*11.));
			color+=.04*vec3(1.,.58,.18)*sin(t*3.+seed);
		}
		if(mode==23){
			// A continuous curved casing under the shop's luminous tubing.
			float oval=length((p-vec2(.382,.658))*vec2(2.851,3.259));
			float can=length((p-vec2(.841,.73))*vec2(7.43,4.28));
			float loop=length((p-vec2(.573,.548))*vec2(2.763,1.891));
			float wire=(1.-smoothstep(1.,1.19,loop))*smoothstep(.85,.92,loop)*step(p.y,.55);
			a*=max(wire,max(1.-smoothstep(.959,1.005,can),1.-smoothstep(.965,1.066,oval)));
			color*=.91+.12*sin(t*1.67);
		}
		if(mode==24) a*=1.-smoothstep(.982,1.,length(q));
		if(mode==20){
			// Isolate only the luminous glass from the old storefront.
			float neon=smoothstep(.45,.85,img.r);
			color*=.97+.036*sin(t*6.21)-.20*step(.974,sin(t*1.11)*cos(t*.47));
			a*=neon;
		}
		if(mode==18){
			float lines=fract(st.y*6.2);
			color*=mix(.53,1.,smoothstep(.012,.09,lines));
		}
		if(mode==19){
			// Perspective tinted glass. The screen side reflects the lobby.
			color=mix(color,ink.rgb,.18);
			color+=vec3(.11,.16,.16)*band(p.x+.31*p.y,.61,.078);
		}
	}else if(mode==3){
		// Interior glazing. A stationary bead holds, lengthens and releases.
		float edge=1.-smoothstep(.0,.18,min(min(st.x,st.y),min(world_size.x-st.x,world_size.y-st.y)));
		float streak=0.;
		for (int i=0;i<2;i++){
			float k=float(i);
			vec2 uv=st*vec2(7.5+k*5.1,1.36+k*.81);
			float n=hash(vec2(floor(uv.x),seed+k*10.));
			float phase=t*(.19+.38*n)+n*17.;
			float slide=floor(phase)+smoothstep(.04,.91,fract(phase));
			uv.y-=slide+n*5.;
			vec2 cell=floor(uv);
			float m=hash(cell+117.+k);
			vec2 r=fract(uv)-vec2(.19+.62*m,.22+.47*n);
			r.x+=.017*sin(r.y*12.+n*41.);
			float bead=circle(r*vec2(1.,5.6),.061,.023);
			float trail=(1.-smoothstep(.006,.036,abs(r.x)))*smoothstep(-.41,.0,r.y)*(1.-step(.0,r.y));
			streak+=step(.39,m)*(bead*.80+trail*.34);
		}
		float reflection=pow(max(0.,cos((p.x+.16*p.y+sin(seed)*.21)*7.2)),33.);
		color+=vec3(.41,.46,.46)*streak;
		a*=.115+.16*edge+.105*reflection+streak*wet;
	}else if(mode==4){
		float r=dot(q,q);
		a*=max(0.,exp(-r*3.91)-.021)*(.96+.04*sin(t*2.46+seed));
	}else if(mode==5){
		float u=st.x*4.+seed;
		float y=st.y*.82-t*.196;
		float n=.58+.20*sin(u*.79+y*4.1+t*.28)+.12*sin(u*2.1+y*6.8+t*.466);
		a*=max(0.,1.-dot(q,q))*n;
	}else if(mode==6){
		// A reflected strip broken up by the wet street.
		float m=hash(vec2(floor(st.y*46.),floor(t*4.7)));
		float width=max(.026,.55-.33*p.y);
		a*=pow(1.-p.y,1.63)*(.46+.54*m)*(1.-smoothstep(.0,width,abs(q.x+.045*sin(st.y*63.+t*2.3)*m)));
	}else if(mode==7){
		vec2 u=p;
		float cell=floor(u.x*46.);
		float n=hash(vec2(cell,seed));
		float line=fract(u.x*46.+sin(u.y*4.+cell+t)*.29);
		float bright=.41+.46*pow(max(0.,cos(u.y*27.-t*12.+n*41.)),3.);
		color*=.52+bright+n*.31;
		a*=smoothstep(.0,.04,u.y)*(1.-smoothstep(.73,1.,u.y))*(.43+.48*n)*(.84+.16*line)*(1.-smoothstep(.58,1.,abs(q.x)));
	}else if(mode==9){
		float f=abs(q.x/(.21+.79*p.y));
		a*=(1.-smoothstep(.32,1.,f))*(1.-p.y)*(.88+.12*sin(t*1.12+seed));
	}else if(mode==10){
		float angle=atan(q.y,q.x)+t*strength+seed;
		float r=length(q);
		float blade=step(.03,cos(angle*5.-2.4*r))*(1.-smoothstep(.84,.91,r));
		float hub=1.-smoothstep(.12,.19,r);
		float rings=band(r,.94,.024)+band(r,.236,.047);
		color*=.51+.26*cos(angle*5.-2.4*r)+rings*.74+hub;
		a*=clamp(rings+blade+hub,0.,1.);
	}else if(mode==26){
		// Distance is measured from each leading stile. Trimming the rear edge
		// inside the pocket must not squash the safety markings on the glass.
		float u=(flip<0.?1.-p.x:p.x)*trim*world_size.x;
		float v=(1.-p.y)*world_size.y;
		float stripe=1.-smoothstep(.081,.092,abs(v-1.17));
		float flank=band(v,1.29,.008)+band(v,1.055,.007);
		float border=1.-smoothstep(.028,.038,u);
		float rail=1.-smoothstep(.044,.057,min(v,world_size.y-v));
		float bevel=band(u,.028,.004)+band(v,.052,.004);
		float marks=smoothstep(.21,.31,fract((u-.65*v)*4.28));
		float light=u*flip+.36*v+.83*VIEW.x;
		float beam=band(light,.58,.048)+band(light,.67,.009)+band(light,-.14,.036);
		float sheen=.08+.11*pow(max(0.,1.-abs(VIEW.z)),.61)+.025*cos(5.1*light);
		color=mix(vec3(.025,.17,.19),vec3(.23,.78,.73),.56*beam+.48*stripe);
		color+=vec3(.13,.28,.27)*marks*stripe;
		a=sheen+.12*beam+stripe*(.21+.28*marks)+.35*flank;
		float frame=max(rail,border);
		color=mix(color,vec3(.018,.042,.061),frame)+vec3(.1,.21,.22)*bevel;
		a=max(a,frame*.994);
	}else if(mode==25){
		vec2 pane=vec2(p.x,1.-(1.-p.y)*trim);
		float border=1.-smoothstep(.008,.023,min(min(pane.x,1.-pane.x),min(pane.y,1.-pane.y)));
		float streak=band(pane.x+.55*pane.y,.54,.023)+band(pane.x+.55*pane.y,.62,.006);
		float scan=pow(max(.0,cos(pane.y*6.28-clock*.94)),47.);
		float stripe=1.-smoothstep(.009,.018,abs(pane.y-.276));
		color=mix(color,vec3(.69,.91,1.),.35*streak+.49*border+.45*scan);
		a*=.168+.38*border+.24*streak+.24*stripe+.14*scan;
	}else if(mode==22){
		// Fixed convex cover in front of the moving washing drum.
		float r=length(q);
		float rim=smoothstep(.80,.845,r)*(1.-smoothstep(.955,.994,r));
		float shine=smoothstep(.95,1.,cos(atan(q.y,q.x)+1.01));
		float wash=pow(max(0.,1.-length((q-vec2(.18,-.49))*vec2(.84,1.81))),3.);
		float arc=band(r,.726,.012)*shine;
		color=mix(vec3(.29,.46,.53),color,rim)*(.41+.42*shine+.04*sin(35.*r));
		color+=vec3(.93,.83,.69)*(wash*.73+arc*.85+band(r,.944,.014)*(.18+shine*.54));
		a*=clamp(.086*step(r,.831)+rim*.64+wash*.56+arc*.89,0.,1.);
	}else if(mode==21){
		float r=length(q);
		float grill=abs(fract(r*6.35)-.5);
		float cut=1.-smoothstep(.96,1.,r);
		float rings=1.-smoothstep(.031,.114,grill);
		float spokes=1.-smoothstep(.009,.036,abs(sin(atan(q.y,q.x)*4.))*r);
		color*=.47+.41*abs(q.y)+.26*step(r,.175);
		a*=cut*clamp(max(max(spokes,.79*rings),step(r,.148)),0.,1.);
	}else if(mode==13){
		// Surface rain between buildings, aligned in metres.
		vec2 v=vec2((st.x+.113*st.y)*6.1,st.y*.71);
		float n=hash(vec2(floor(v.x),seed));
		v.y-=t*(3.1+2.4*n)+n*21.;
		float r=fract(v.y);
		a*=step(.46,hash(floor(v)))*(1.-smoothstep(.006,.052,abs(fract(v.x)-.5)))*smoothstep(.77,1.,r);
	}else if(mode==17){
		a*=clamp((1.-p.y)*(.33+.47*step(.94,fract(st.y*24.-t*1.74))),.0,1.);
		color+=vec3(.08,.25,.24)*band(fract(t*.37-p.y),.5,.018);
	}
	if(a<.003) discard;
	ALBEDO=color;
	ALPHA=clamp(a,0.,1.);
}
