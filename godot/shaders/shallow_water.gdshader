shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform vec3 water_color : source_color = vec3(0.16, 0.52, 0.61);

float wave(vec2 p, float t) {
	return sin(p.x * 1.7 + p.y * 2.1 + t) * 0.5 + cos(p.x * 2.4 - p.y * 1.2 - t * 0.8) * 0.5;
}

void fragment() {
	float ripple = wave(UV * 12.0, TIME * 0.8);
	float fine = sin((UV.x + UV.y) * 68.0 + TIME * 1.3);
	float edge = smoothstep(0.0, 0.10, UV.x) * smoothstep(0.0, 0.10, UV.y) * (1.0 - smoothstep(0.90, 1.0, UV.x)) * (1.0 - smoothstep(0.90, 1.0, UV.y));
	ALBEDO = water_color * (0.82 + ripple * 0.11 + fine * 0.035);
	ROUGHNESS = 0.25;
	METALLIC = 0.08;
	EMISSION = water_color * 0.10;
	// Ripples and aerated water where Silverfall hits the upstream pool.
	float impact = length((UV-vec2(0.5,0.125))*vec2(1.0,5.2));
	float foam = 1.0-smoothstep(0.24,0.44,impact+0.056*ripple+0.025*fine);
	float glint = pow(max(0.0,sin(UV.y*228.0+5.0*ripple+2.7*fine-TIME*2.6)),9.0);
	vec3 sky = mix(vec3(0.035,0.21,0.32),vec3(0.29,0.26,0.56),0.5+0.5*ripple);
	EMISSION += sky*0.44 + vec3(0.31,0.84,0.92)*(0.12*glint+foam*(0.69+0.16*ripple+0.13*fine));
	ALPHA = 0.78 + edge * 0.18;
}
