shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Project in metres so long partitions and narrow door reveals share one panel scale.
uniform vec4 enamel : source_color = vec4(.40,.48,.52,1.);
uniform vec4 lower_enamel : source_color = vec4(.24,.30,.34,1.);
uniform vec2 panel_size = vec2(1.32, 1.82);
uniform float exposure : hint_range(0., 1.) = .32;
uniform float skirt_height = .86;
instance uniform float storey_base = 0.;
instance uniform bool toe_marking = false;
varying vec3 pos;
varying vec3 face;

float hash_at(vec2 p) {
	vec3 n = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	n += dot(n, n.yzx + 33.33);
	return fract((n.x + n.y) * n.z);
}
float noise_at(vec2 p) {
	vec2 i = floor(p);
	vec2 t = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash_at(i),hash_at(i+vec2(1.,0.)),t.x),
		mix(hash_at(i+vec2(0.,1.)),hash_at(i+1.),t.x),t.y);
}
float ink(float d, float width, float aa) {
	return 1. - smoothstep(width-aa, width+aa, d);
}
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	face = MODEL_NORMAL_MATRIX * NORMAL;
}
void fragment() {
	vec2 p = vec2(abs(face.x) > abs(face.z) ? pos.z : pos.x, pos.y-storey_base);
	if (abs(face.y) > .8) { p = pos.xz; }
	float aa = clamp(max(fwidth(p.x),fwidth(p.y))*.55,.003,.045);
	vec2 grid = (p - vec2(.16,skirt_height)) / panel_size;
	vec2 id = floor(grid);
	vec2 q = fract(grid) * panel_size;
	vec2 edge = min(q,panel_size-q);
	float dist = min(edge.x,edge.y);
	float seed = hash_at(id);
	vec2 pixel = floor(p*64.)/64.;
	float blot = noise_at(pixel * vec2(2.7,1.25));
	float chips = noise_at(pixel*22.)*.52 + noise_at(pixel*6.)*.48;
	float lower = 1.-smoothstep(skirt_height-.009,skirt_height+.009,p.y);
	vec3 paint = mix(enamel.rgb,lower_enamel.rgb,lower);
	paint *= (.89+.20*seed) * (.96+.07*blot);
	// Rain gathers below vertical joints; chips concentrate on hems and corners.
	float rain = exp(-edge.x*7.) * (.28+.72*blot) * smoothstep(.2,.85,noise_at(pixel*vec2(18.,1.1)));
	paint *= 1.-exposure*(rain*.31+.22*exp(-max(0.,p.y)*4.)*blot);
	float wear = smoothstep(.65,.77,chips + .25*exp(-dist*17.))*exposure;
	paint = mix(paint,vec3(.24,.176,.119),wear*.75);
	paint *= 1.+.17*ink(abs(min(q.x,panel_size.y-q.y)-.022),.008,aa);
	paint *= 1.-.51*ink(dist,.012,aa);
	float trim = abs(p.y-skirt_height);
	paint *= 1.-.42*ink(trim,.026,aa);
	paint += vec3(.047,.051,.049)*ink(abs(p.y-skirt_height-.029),.009,aa);
	// Two recessed fasteners per plate and occasional service grilles.
	float pin = length(edge-vec2(.065,.068));
	paint *= 1.-.55*ink(pin,.021,aa);
	if (seed > .67 && q.y < .36 && q.y > .18 && q.x > .13 && q.x < .55) {
		float slit = abs(fract((q.y-.18)/.048)-.5)*.048;
		paint *= 1.-.38*ink(slit,.008,aa);
	}
	// A short painted chevron at the exposed toe of the entrance jamb.
	if (toe_marking) {
		float stripes = smoothstep(.43,.52,fract((p.x-p.y)*3.4));
		float edge_stamp = 1.-smoothstep(.45,.49,abs(p.x-MODEL_MATRIX[3].x));
		float stamp = smoothstep(.09,.105,p.y)*(1.-smoothstep(.26,.28,p.y))*edge_stamp;
		paint = mix(paint,vec3(.42,.259,.084),stamp*stripes*(.76-.56*wear));
	}
	ALBEDO = paint;
	ROUGHNESS = .80 + .11*blot;
	SPECULAR = .28;
}

