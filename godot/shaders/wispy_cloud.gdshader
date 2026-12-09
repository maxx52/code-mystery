shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec3 cloud_tint : source_color = vec3(1.0, 0.83, 0.75);

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(2.2, 1.0);
	float left_billow = 1.0 - smoothstep(0.14, 0.66, length(p + vec2(-0.2, 0.01)));
	float right_billow = 1.0 - smoothstep(0.12, 0.58, length(p + vec2(0.22, -0.02)));
	float cloud = max(left_billow, right_billow);
	ALBEDO = cloud_tint;
	EMISSION = cloud_tint * 0.12;
	ALPHA = cloud * 0.42;
}
