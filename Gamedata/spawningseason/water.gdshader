shader_type spatial;
render_mode cull_disabled, unshaded;
uniform float river_time;
varying vec2 p;
void vertex(){
	p = VERTEX.xz;
	VERTEX.y += 0.06*sin(p.y*2.1-river_time*2.0+sin(p.x))+0.032*sin(p.x*3.1+p.y*1.2-river_time);
}
void fragment(){
	float a = sin(p.y*9.0-river_time*3.2+2.4*sin(p.x*2.1+p.y*0.4));
	float crest = smoothstep(0.89,1.0,a)*smoothstep(0.1,0.95,sin(p.x*2.8+p.y*1.35-river_time));
	float tier = p.x > 2.5 ? 0.0 : clamp(5.0-floor((abs(p.x)+0.15)/0.70),1.0,5.0);
	crest *= smoothstep(2.0,5.0,tier);
	ALBEDO = mix(vec3(0.08,0.37,0.40),vec3(0.57,0.82,0.79),crest);
	ALPHA = 0.13+0.26*crest;
}


