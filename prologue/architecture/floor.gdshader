shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform int finish : hint_enum("Public terrazzo","Rubber access tile","Workshop steel") = 0;
uniform vec4 body : source_color = vec4(.48,.51,.50,1.);
uniform vec4 border : source_color = vec4(.29,.35,.36,1.);
uniform vec2 module = vec2(1.34,1.34);
varying vec2 metres;
varying vec2 perimeter;

float hash_at(vec2 p) {
	vec3 n = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	n += dot(n, n.yzx + 33.33);
	return fract((n.x+n.y)*n.z);
}
void vertex() {
	vec2 span = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	metres = (VERTEX.xz+.5)*span;
	perimeter = span;
}
void fragment() {
	vec2 p = metres;
	float aa = clamp(max(fwidth(p.x),fwidth(p.y))*.55,.002,.05);
	vec2 joint = min(fract(p/module),1.-fract(p/module))*module;
	float line = min(joint.x,joint.y);
	vec2 room_edge = min(p,perimeter-p);
	float margin = min(room_edge.x,room_edge.y);
	float trim = 1.-smoothstep(.34-aa,.34+aa,margin);
	vec3 base = mix(body.rgb,border.rgb,trim);
	float tile = hash_at(floor(p/module));
	base *= .92+.14*tile;
	float detail = 1.-smoothstep(.014,.045,aa);
	float rough = .83;
	if (finish == 0) {
		// Large stone chips embedded in the binder. Detail fades with distance.
		vec2 cell = floor(p*23.);
		float seed = hash_at(cell);
		vec2 center = .23+.54*vec2(hash_at(cell+9.),hash_at(cell+2.1));
		vec2 chip = fract(p*23.)-center;
		chip.x += chip.y*(seed-.5)*1.4;
		float radius = .06+.17*seed;
		float shape = abs(chip.x)+abs(chip.y)*(.65+.9*hash_at(cell+4.));
		float fleck = 1.-smoothstep(radius-.045,radius+.045,shape);
		base *= 1.+detail*fleck*(hash_at(cell+7.4)-.43)*1.34;
		float brass = 1.-smoothstep(.01-aa,.01+aa,abs(margin-.38));
		base = mix(base,vec3(.28,.217,.119),brass*.85);
		rough = .67+.1*tile;
	} else if (finish == 1) {
		vec2 d = fract(p/.096)-.5;
		float stud = 1.-smoothstep(.18,.32,length(d));
		base *= 1.+detail*.18*stud;
		float screw = 1.-smoothstep(.012,.032,length(joint-vec2(.062)));
		base *= 1.-.38*screw;
	} else {
		vec2 cell = floor(p/vec2(.115,.125));
		vec2 q = fract(p/vec2(.115,.125))-.5;
		q.x += q.y * (mod(cell.x+cell.y,2.)<1. ? .63 : -.63);
		float rib = 1.-smoothstep(.68,1.,abs(q.x)*6.+abs(q.y)*2.6);
		base *= 1.+detail*.32*rib;
		float band = 1.-smoothstep(.026-aa,.026+aa,abs(margin-.40));
		base = mix(base,vec3(.37,.23,.085),band*.76);
		rough = .76;
	}
	base *= 1.-.4*(1.-smoothstep(.009-aa,.009+aa,line));
	ALBEDO = base;
	ROUGHNESS = rough;
	SPECULAR = .24;
}

