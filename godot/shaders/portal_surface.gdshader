shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Three interwoven streams of light, seen from either face of the gate.
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 1.5;
	float r = length(p);
	float a = atan(p.y, p.x + 0.00001);
	float wave = sin(4.0*a + 12.0*r - TIME*0.9);
	float phase = a*3.0 + 17.0*r - TIME*1.6 + 0.58*wave;
	float streams = pow(0.5 + 0.5*cos(phase), 7.0);
	float threads = pow(0.5 + 0.5*cos(phase*3.0+wave), 12.0);
	float rim = abs(r-0.965);
	float pulse = 0.9 + 0.1*sin(TIME*1.8);
	float spark = pow(0.5+0.5*cos(a*12.0+TIME*0.4), 16.0)*exp(-abs(r-0.83)*60.0);
	vec3 water = mix(vec3(0.035,0.22,0.64),vec3(0.02,0.96,0.99),0.56+0.23*wave+0.2*streams);
	float light = exp(-7.0*r)*pulse*1.6 + exp(-rim*36.0) + spark;
	light += (0.51*streams+0.22*threads)*smoothstep(0.0,0.2,r);
	ALBEDO = mix(water,vec3(0.9,1.0,1.0),clamp(light,0.0,1.0));
	ALPHA = mix(0.95,0.55*exp(-rim*7.0),smoothstep(0.96,1.0,r))*(1.0-smoothstep(1.33,1.5,r));
}
