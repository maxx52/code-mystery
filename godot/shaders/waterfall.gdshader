shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 water_color : source_color = vec4(0.35,0.78,0.91,0.82);

void fragment(){
	float x = UV.x;
	float t = UV.y - TIME*0.74;
	float current = x*89.0 + 1.3*sin(x*26.0 + t*7.0) + 0.6*cos(x*72.0-t*16.0);
	float threads = pow(0.5+0.5*sin(current),4.0);
	float spray = 0.5+0.5*cos(31.0*t+current*0.74);
	float foam = smoothstep(0.77,0.965,UV.y+0.08*spray);
	float edge = smoothstep(0.0,0.07,min(x,1.0-x));
	float shine = 0.34*threads+0.12*spray + 0.25*(1.0-UV.y);
	ALBEDO = mix(water_color.rgb*vec3(0.6,0.86,1.0),vec3(0.83,1.0,1.0),min(1.0,shine+foam));
	ALPHA = edge * min(1.0,water_color.a+0.11*threads+foam);
}
