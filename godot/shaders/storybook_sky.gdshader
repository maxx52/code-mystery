shader_type sky;
uniform bool evening = false;

uniform vec3 zenith_color : source_color = vec3(0.16, 0.32, 0.63);
uniform vec3 upper_horizon_color : source_color = vec3(0.52, 0.76, 0.95);
uniform vec3 sunset_color : source_color = vec3(1.0, 0.73, 0.56);
uniform sampler2D cloud_alpha_map : source_color, repeat_enable, filter_linear_mipmap;

void sky() {
	vec3 direction = normalize(EYEDIR);
	float elevation = max(direction.y, 0.0);
	vec3 horizon = mix(upper_horizon_color, sunset_color, 0.38 + 0.32 * direction.x);
	COLOR = mix(horizon, zenith_color, smoothstep(0.0, 0.75, elevation));
	float sun_distance = distance(direction, normalize(vec3(0.42, 0.25, -0.87)));
	float sun_disc = 1.0 - smoothstep(0.018, 0.034, sun_distance);
	float sun_halo = exp(-sun_distance * 24.0) * 0.32;
	COLOR = mix(COLOR, vec3(1.0, 0.79, 0.58), clamp(sun_disc + sun_halo, 0.0, 1.0));
	// The equirectangular cloud atlas is seamless and needs only one texture sample.
	vec2 cloud_uv = vec2(atan(direction.z, direction.x) / TAU + 0.5, 0.5 - asin(clamp(direction.y, -1.0, 1.0)) / PI);
	vec4 cloud = texture(cloud_alpha_map, cloud_uv);
	COLOR = mix(COLOR, cloud.rgb, cloud.a * 0.52);
	if (evening) {
		vec3 dusk = mix(vec3(0.61, 0.32, 0.48), vec3(0.065, 0.075, 0.24), smoothstep(0.0, 0.4, elevation));
		vec3 cell = direction * 105.0;
		vec3 id = floor(cell);
		float h = fract(sin(dot(id, vec3(13.71, 41.53, 5.19))) * 1389.57);
		float star = smoothstep(0.92, 1.0, h) * (1.0 - smoothstep(0.01, 0.21, length(fract(cell) - 0.5)));
		float moon = distance(direction, normalize(vec3(-0.185, 0.223, -0.95)));
		COLOR = dusk + star * smoothstep(0.02, 0.2, elevation) + vec3(0.4,0.46,0.7) * exp(-moon * 13.0);
		COLOR = mix(COLOR, vec3(1.0,0.94,0.8), 1.0 - smoothstep(0.036,0.039,moon));
		COLOR = mix(COLOR, cloud.rgb * vec3(0.63,0.44,0.72), cloud.a * 0.34);
	}
}
