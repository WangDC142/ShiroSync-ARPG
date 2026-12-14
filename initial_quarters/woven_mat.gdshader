shader_type spatial;
void fragment() {
	vec2 p = floor(UV*vec2(126.0,60.0))/vec2(126.0,60.0);
	vec2 edge=min(p,1.0-p)*vec2(2.1,1.);
	float rim=min(edge.x,edge.y);
	vec2 tile=abs(fract(p*vec2(7.,3.))-.5);
	float diamond=tile.x+tile.y;
	vec3 ochre=vec3(.28,.145,.061), wine=vec3(.18,.047,.033), linen=vec3(.42,.30,.16);
	vec3 col=mix(ochre,linen,step(.54,diamond));
	col=mix(col,wine,1.-step(.26,diamond));
	if(rim<.075) col=mix(wine,ochre,step(.5,fract((p.x*2.1+p.y)*80.)));
	if(rim<.019) col=wine;
	ALBEDO=col*(.87+.13*mod(floor(p.x*126.)+floor(p.y*60.),2.));
	ROUGHNESS=1.;
}