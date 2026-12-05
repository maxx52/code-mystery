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
	ALPHA = 0.72 + edge * 0.18;
}
