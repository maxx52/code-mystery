shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled, unshaded;

uniform vec4 water_color : source_color = vec4(0.35, 0.78, 0.91, 0.82);
uniform float flow_speed = 0.46;

void vertex() {
	VERTEX.x += sin(VERTEX.y * 3.2 + TIME * flow_speed) * 0.10;
	VERTEX.z += cos(VERTEX.y * 2.4 + TIME * flow_speed * 0.7) * 0.04;
}

void fragment() {
	float flow = UV.y * 18.0 + TIME * flow_speed * 3.0;
	float streaks = pow(max(0.0, sin(UV.x * 36.0 + sin(flow * 0.5) * 2.0)), 7.0);
	float foam_line = smoothstep(0.0, 0.12, UV.y) * (1.0 - smoothstep(0.12, 0.34, UV.y));
	float edges = smoothstep(0.0, 0.08, UV.x) * (1.0 - smoothstep(0.92, 1.0, UV.x));
	float ripple = 0.84 + 0.12 * sin(flow + UV.x * 8.0) + streaks * 0.34;
	ALBEDO = mix(water_color.rgb * ripple, vec3(0.78, 0.96, 1.0), foam_line * 0.68 + streaks * 0.28);
	ALPHA = water_color.a * edges * (0.72 + streaks * 0.20 + foam_line * 0.2);
	EMISSION = water_color.rgb * (0.08 + streaks * 0.18);
}
