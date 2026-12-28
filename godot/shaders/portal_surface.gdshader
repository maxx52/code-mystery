shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec3 portal_color : source_color = vec3(0.54, 0.30, 0.94);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x + 0.00001);
	float spiral = sin(a * 3.0 - r * 9.0 + TIME * 1.1);
	float wave = sin(27.0 * r + 2.3 * spiral - TIME * 1.8);
	float ribbon = pow(0.5 + 0.5 * wave, 5.0) * smoothstep(0.06, 0.4, r);
	float halo = 1.0 - smoothstep(0.0, 0.11, abs(r - 0.93));
	float stars = pow(0.5 + 0.5 * cos(a * 16.0 + TIME * 0.55), 12.0)
		* (1.0 - smoothstep(0.0, 0.035, abs(r - 0.81)));
	vec3 hue = mix(portal_color, vec3(0.2, 0.84, 0.99), 0.3 + 0.25 * spiral + 0.35 * ribbon);
	ALBEDO = mix(hue, vec3(0.95, 0.86, 1.0), clamp(halo * 0.8 + stars + 0.3 * ribbon, 0.0, 1.0));
	ALPHA = (0.66 + 0.23 * ribbon + 0.11 * halo) * (1.0 - smoothstep(0.96, 1.0, r));
}
