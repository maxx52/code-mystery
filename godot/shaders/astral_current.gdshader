shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

// Sweep a camera-facing cross section along the curve. UV.x measures distance
// along the current and UV.y is the signed offset from its spine.
void vertex(){
	vec3 tangent = (MODELVIEW_MATRIX * vec4(NORMAL,0.0)).xyz;
	vec3 center = (MODELVIEW_MATRIX * vec4(VERTEX,1.0)).xyz;
	vec3 side = cross(tangent,normalize(-center));
	center += side * inversesqrt(max(dot(side,side),0.0001)) * (UV.y-.5)*1.25;
	POSITION = PROJECTION_MATRIX*vec4(center,1.0);
}

void fragment(){
	float t = UV.x;
	float y = UV.y-.5;
	float wave = sin(17.0*t - 1.4*TIME)*sin(3.14159*t);
	float core = abs(y-.048*wave);
	float thread = abs(y+.073*wave);
	float beam = exp(-core*16.0)*.64 + exp(-core*132.0) + .62*exp(-thread*105.0);
	vec2 grid = vec2(t*42.0-TIME*2.7,y*10.0);
	float h = fract(sin(dot(floor(grid),vec2(51.34,7.29)))*752.12);
	vec2 d = abs(fract(grid)-.5);
	float dust = smoothstep(.57,.98,h)*exp(-length(d)*11.0);
	float star = exp(-abs(fract(t-TIME*.12)-.5)*82.0);
	float glint = exp(-core*7.0)*pow(star,8.0)+star*exp(-core*54.0);
	ALBEDO = vec3(.12,.88,1.0)*beam+vec3(.99,.88,.53)*(glint+2.3*dust)+vec3(.78,1.0,1.0)*exp(-core*105.0);
	ALPHA = (1.0-smoothstep(.23,.48,abs(y)))*smoothstep(0.0,.045,t)*(1.0-smoothstep(.96,1.0,t));
}
