shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled, unshaded;

uniform vec3 portal_color : source_color = vec3(0.54, 0.30, 0.94);

void fragment() {
	vec2 p = UV - vec2(0.5);
	float radius = length(p);
	float angle = atan(p.y, p.x);
	float spiral = sin(angle * 5.0 - radius * 38.0 + TIME * 1.4);
	float wave = sin(radius * 54.0 - TIME * 2.2 + angle * 2.0);
	float rim = smoothstep(0.49, 0.39, radius) * smoothstep(0.12, 0.22, radius);
	float heart = smoothstep(0.38, 0.04, radius) * 0.26;
	float rune_glow = pow(max(0.0, spiral * 0.5 + 0.5), 10.0) * smoothstep(0.22, 0.48, radius);
	float alpha = clamp(rim * (0.25 + 0.22 * wave + rune_glow * 0.7) + heart, 0.0, 0.78);
	ALBEDO = mix(portal_color, vec3(0.28, 0.86, 0.96), clamp(wave * 0.32 + rune_glow, 0.0, 0.82));
	EMISSION = ALBEDO * (0.55 + rune_glow * 2.4);
	ALPHA = alpha;
}
