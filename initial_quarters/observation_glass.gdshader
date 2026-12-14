shader_type spatial;
render_mode unshaded, cull_disabled;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise_at(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(cell),hash(cell+vec2(1,0)),f.x),
		mix(hash(cell+vec2(0,1)),hash(cell+vec2(1,1)),f.x),f.y);
}
void fragment() {
	vec2 p = floor(UV*vec2(480.0,234.0))/vec2(480.0,234.0);
	float clouds = noise_at(p*7.0)*.55+noise_at(p*16.0)*.29+noise_at(p*43.0)*.16;
	float belt = exp(-abs(p.y-(.68-.20*p.x+.105*sin(p.x*6.0)+.32*(clouds-.5)))*10.0);
	vec3 sky = mix(vec3(.002,.005,.017),vec3(.012,.021,.060),clouds);
	sky += belt*clouds*clouds*vec3(.065,.18,.49);
	vec2 cell=floor(p*vec2(480.0,234.0));
	float star=hash(cell);
	sky += step(.991,star)*pow(hash(cell+23.0),3.)*vec3(.46,.60,.78);
	ALBEDO = sky;
}