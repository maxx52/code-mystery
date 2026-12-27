shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float t = TIME * 1.8 + MODEL_MATRIX[3].x;
	VERTEX.z += UV.y * (0.13 + 0.075 * sin(t + UV.x * 5.0 - UV.y * 3.0));
	VERTEX.y += UV.y * UV.y * abs(UV.x - 0.5) * 0.78;
}
void fragment() {
	vec2 p = vec2(UV.x - 0.5, (UV.y - 0.44) * 2.7);
	float hem = min(min(UV.x, 1.0 - UV.x), (1.0 - UV.y) * 2.7);
	float trim = smoothstep(0.02, 0.03, hem) * (1.0 - smoothstep(0.065, 0.075, hem));
	float star = 1.0 - smoothstep(0.31, 0.34, sqrt(abs(p.x)) + sqrt(abs(p.y) * 0.65) - 0.23);
	float orbit = 1.0 - smoothstep(0.009, 0.022, abs(length(p) - 0.29));
	vec3 cloth = mix(vec3(0.11, 0.08, 0.32), vec3(0.36, 0.12, 0.55), UV.y);
	ALBEDO = mix(cloth, vec3(1.0, 0.78, 0.33), max(trim, max(star, orbit))) * (0.86 + 0.14 * sin(UV.x * 18.0 + UV.y));
}
