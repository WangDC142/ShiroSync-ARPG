shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 asphalt : source_color = vec4(0.22, 0.25, 0.28, 1.0);
uniform vec4 concrete : source_color = vec4(0.47, 0.51, 0.54, 1.0);
uniform vec4 grate_steel : source_color = vec4(0.29, 0.33, 0.35, 1.0);
uniform vec4 ochre : source_color = vec4(0.86, 0.61, 0.29, 1.0);
uniform vec4 chalk : source_color = vec4(0.77, 0.77, 0.69, 1.0);
// -1 selects the profile from the generated sidewalk mesh. 0 is road, 5 is a service lid.
uniform int surface_kind = 0;
varying vec2 street;
varying vec2 local_xz;

float hash(vec2 p) {
	vec3 n = fract(p.xyx * vec3(.1031, .1030, .0973));
	n += dot(n, n.yzx + 33.33);
	return fract((n.x + n.y) * n.z);
}

float noise_at(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
	           mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}

float band(float distance_to_line, float half_width, float aa) {
	return 1.0 - smoothstep(half_width-aa,half_width+aa,distance_to_line);
}


void vertex() {
	street = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
	local_xz = VERTEX.xz;
}

void fragment() {
	vec2 p = street;
	int kind = surface_kind < 0 ? int(round(UV2.x)) : surface_kind;
	float aa = clamp(max(fwidth(p.x), fwidth(p.y))*.5,.002,.055);
	float stone = noise_at(p*2.1);
	float grit = mix(noise_at(p*72.),.5,smoothstep(.008,.033,aa));
	float wear = smoothstep(.14,.47,grit*.72+stone*.28);
	vec3 tar = asphalt.rgb*(.72+.24*noise_at(p*.64)+.15*stone+.20*grit);
	vec3 color = tar;
	float metal = 0.0;
	float rough = .92;
	if (kind == 0) {
		float x_line = abs(abs(p.x)-14.);
		float z_line = min(abs(p.y),abs(abs(p.y)-18.));
		bool east_west = z_line<x_line;
		float along = east_west ? p.x : p.y;
		float axis = min(x_line,z_line);
		float straight = east_west ? 1.-smoothstep(11.1,12.2,abs(p.x)) :
			(1.-smoothstep(15.0,16.3,abs(p.y)))*smoothstep(2.1,2.8,abs(p.y));
		float dash = band(axis,.027,aa)*band(abs(fract((along+.4)/3.4)-.5)*3.4,.48,aa)*straight;
		vec2 turn = abs(p)-vec2(12.35,16.35);
		if (turn.x>0. && turn.y>0.) {
			float arc_length = atan(turn.y,turn.x)*1.65;
			dash = max(dash,band(abs(length(turn)-1.65),.027,aa)*band(abs(arc_length-1.30),.49,aa));
		}
		color = mix(color,ochre.rgb,.77*dash*wear);
		float stop_bar = band(abs(abs(p.x)-11.68),.070,aa)*band(abs(p.y*sign(p.x)-.83),.58,aa);
		color = mix(color,chalk.rgb,.73*stop_bar*wear);
	} else if (kind == 1 || kind == 2 || kind == 6) {
		vec2 tile = vec2(p.x*.5,p.y);
		tile.x += .5*mod(floor(tile.y),2.);
		vec2 seam = min(fract(tile),1.-fract(tile))*vec2(2.,1.);
		float gap = kind==2 ? abs(fract(UV.x/1.25+.5)-.5)*1.25 : min(seam.x,seam.y);
		float dirt = (1.-smoothstep(.32,1.03,UV.y))*noise_at(p*vec2(4.2,1.2));
		color = concrete.rgb*(.72+.19*hash(floor(tile))+.16*stone+.14*grit-.31*dirt);
		color *= 1.-.55*band(gap,.012,aa)+.12*band(abs(gap-.026),.009,aa);
		if (kind==6) { color *= vec3(.70,.75,.77); }
		if (kind==2) {
			color *= vec3(.93,.94,.90);
			color *= 1.-.26*band(abs(UV.y-.308),.009,aa);
			float ticks = band(abs(UV.y-.265),.026,aa)*band(abs(fract(UV.x/2.)-.5)*2.,.19,aa);
			color = mix(color,ochre.rgb,.67*ticks*wear);
		}
		float warning = smoothstep(.98,1.,UV2.y)*band(abs(UV.y-.76),.135,aa);
		vec2 studs = (fract(p/.105)-.5)*.105;
		float dot_top = band(length(studs),.024,aa);
		float dot_shadow = band(length(studs-vec2(.009,.012)),.031,aa);
		color = mix(color,ochre.rgb*(.79-.21*dot_shadow+.31*dot_top),warning*.86);
	} else if (kind == 3) {
		float joint = band(abs(fract(UV.x/1.25+.5)-.5)*1.25,.013,aa);
		float frame = band(abs(UV.y+.103),.075,aa)*(1.-joint);
		// Use a solid end plate across a dropped crossing. The channel continues underneath it.
		float slots = band(abs(fract(UV.x/.14)-.5)*.14,.027,aa)*frame*(1.-smoothstep(.90,1.,UV2.y));
		color = grate_steel.rgb*(1.10-.78*slots-.45*joint+.13*grit);
		metal = .47*(1.-slots);
		rough = .72;
	} else if (kind == 4) {
		float bars = band(abs(fract(p.y/.445)-.5)*.445,.124,aa);
		color = mix(tar,chalk.rgb,.80*bars*wear);
	} else {
		float r = length(local_xz);
		float ring = band(abs(r-.401),.012,aa)+band(abs(r-.337),.009,aa);
		vec2 ribs = abs(fract(vec2(local_xz.x+local_xz.y, local_xz.x-local_xz.y)*10.)-.5)*.1;
		float tread = band(min(ribs.x,ribs.y),.008,aa)*band(r,.32,aa);
		float sockets = band(length(abs(local_xz)-vec2(.259)),.022,aa);
		color = grate_steel.rgb*(1.03-.63*ring+.30*tread-.74*sockets);
		metal = .43;
		rough = .71;
	}
	ALBEDO = color;
	METALLIC = metal;
	ROUGHNESS = rough;
}
