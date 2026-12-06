shader_type spatial;
render_mode cull_disabled;
uniform float river_time;
varying vec3 p;
void vertex(){ p = VERTEX; }
void fragment(){
	vec2 uv = p.xz;
	float grain = fract(sin(dot(floor(uv*38.0),vec2(12.71,73.19)))*4375.54);
	float light = pow(1.0-abs(sin(uv.x*3.1+sin(uv.y*1.9-river_time*0.65)+0.5*cos(uv.y*3.1+river_time))),11.0);
	ALBEDO = COLOR.rgb*(0.77+grain*0.23)+vec3(0.10,0.18,0.13)*light*(1.0-smoothstep(1.0,1.6,p.y));
	ROUGHNESS = 0.93;
}

