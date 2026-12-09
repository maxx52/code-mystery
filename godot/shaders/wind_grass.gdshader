shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform float wind_strength = 0.14;

void vertex() {
	float phase = TIME * 1.25 + INSTANCE_CUSTOM.r * 6.28318;
	float height_factor = clamp(VERTEX.y, 0.0, 1.0);
	VERTEX.x += sin(phase) * wind_strength * height_factor;
	VERTEX.z += cos(phase * 0.73) * wind_strength * 0.42 * height_factor;
}

void fragment() {
	float variation = clamp(COLOR.r, 0.0, 1.0);
	ALBEDO = mix(vec3(0.25, 0.41, 0.16), vec3(0.66, 0.78, 0.34), variation);
	ROUGHNESS = 0.94;
}
