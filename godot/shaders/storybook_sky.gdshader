shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.13, 0.22, 0.42);
uniform vec3 upper_horizon_color : source_color = vec3(0.48, 0.57, 0.72);
uniform vec3 sunset_color : source_color = vec3(0.94, 0.62, 0.48);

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

float fbm(vec2 p) {
	float n = 0.0;
	float amplitude = 0.56;
	for (int i = 0; i < 4; i++) {
		n += noise2(p) * amplitude;
		p = p * 2.03 + vec2(13.7, 5.2);
		amplitude *= 0.5;
	}
	return n;
}

void sky() {
	vec3 direction = normalize(EYEDIR);
	float elevation = clamp(direction.y * 0.5 + 0.5, 0.0, 1.0);
	float blue = smoothstep(0.12, 0.92, elevation);
	vec3 horizon = mix(sunset_color, upper_horizon_color, smoothstep(0.01, 0.30, elevation));
	COLOR = mix(horizon, zenith_color, blue * 0.9);
	float sun_distance = distance(direction, normalize(vec3(0.42, 0.25, -0.87)));
	float sun_disc = 1.0 - smoothstep(0.018, 0.034, sun_distance);
	float sun_halo = exp(-sun_distance * 24.0) * 0.32;
	COLOR = mix(COLOR, vec3(1.0, 0.79, 0.58), clamp(sun_disc + sun_halo, 0.0, 1.0));
	vec2 cloud_uv = vec2(atan(direction.x, direction.z) * 2.0, asin(clamp(direction.y, -1.0, 1.0)) * 1.35);
	float cloud_form = fbm(cloud_uv * vec2(4.0, 6.5) + vec2(TIME * 0.006, -0.8));
	float cloud_cut = smoothstep(0.48, 0.66, cloud_form + noise2(cloud_uv * 13.0) * 0.12);
	float cloud_horizon = (1.0 - smoothstep(0.08, 0.40, elevation)) * (1.0 - smoothstep(0.01, 0.08, elevation));
	float clouds = cloud_cut * cloud_horizon * 0.62;
	COLOR = mix(COLOR, vec3(0.96, 0.78, 0.72), clouds);
}
