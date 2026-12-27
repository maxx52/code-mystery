shader_type sky;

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
}
