shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec3 cloud_tint : source_color = vec3(1.0, 0.83, 0.75);

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(2.2, 1.0);
	float n = noise2(UV * vec2(5.2, 3.8) + vec2(TIME * 0.025, 0.0)) * 0.68 + noise2(UV * vec2(11.0, 7.0) - vec2(TIME * 0.045, 0.0)) * 0.32;
	float edge = 1.0 - smoothstep(0.42, 0.72, length(p));
	float cloud = smoothstep(0.48, 0.7, n) * edge;
	ALBEDO = cloud_tint;
	EMISSION = cloud_tint * 0.18;
	ALPHA = cloud * 0.52;
}
