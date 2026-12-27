shader_type spatial;
render_mode cull_disabled;

varying vec2 basin_position;

void vertex() {
	basin_position = VERTEX.xz;
}

void fragment() {
	float distance_from_center = length(basin_position);
	float rings = sin(distance_from_center * 18.0 - TIME * 1.5);
	float smaller_waves = sin(basin_position.x * 7.0 + basin_position.y * 5.0 + TIME * 0.7);
	float shimmer = smoothstep(0.55, 0.95, rings * 0.5 + 0.5) * 0.12;
	vec3 deep_water = vec3(0.12, 0.43, 0.48);
	vec3 light_water = vec3(0.37, 0.70, 0.68);
	ALBEDO = mix(deep_water, light_water, 0.40 + shimmer + smaller_waves * 0.035);
	ROUGHNESS = 0.23;
	METALLIC = 0.12;
}
