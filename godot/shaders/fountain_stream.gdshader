shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;

void fragment() {
	float flow = sin(UV.y * 28.0 - TIME * 3.0) * 0.5 + 0.5;
	float edge = 1.0 - smoothstep(0.25, 0.5, abs(UV.x - 0.5));
	ALBEDO = mix(vec3(0.35, 0.69, 0.72), vec3(0.75, 0.92, 0.88), flow * 0.5);
	ROUGHNESS = 0.24;
	ALPHA = edge * (0.50 + flow * 0.20);
}
