shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D portrait : source_color, filter_linear_mipmap_anisotropic;
uniform float skin_warmth : hint_range(0.0, 1.0) = 0.65;
uniform float rim_intensity : hint_range(0.0, 1.0) = 0.35;
uniform float hair_highlight : hint_range(0.0, 1.0) = 0.45;
uniform float specular_power : hint_range(0.0, 1.0) = 0.5;

void fragment(){
	vec3 paint = texture(portrait,UV).rgb;
	float luma = dot(paint,vec3(.299,.587,.114));

	// Detect skin regions (warm tones in lower UV area)
	float skin_mask = smoothstep(0.35, 0.6, UV.y) * (1.0 - smoothstep(0.7, 0.85, UV.y));
	float warm = smoothstep(0.0, 0.15, paint.r - paint.b);
	skin_mask *= warm;

	// Skin enhancement: warm undertone, soft blush
	vec3 skin_tone = mix(paint, vec3(.92,.78,.68)*luma, skin_mask*0.25);
	skin_tone = mix(skin_tone, vec3(.85,.55,.45)*luma, skin_mask*skin_warmth*0.15);

	// Hair region (upper portion, darker tones)
	float hair_mask = smoothstep(0.0, 0.35, 1.0 - UV.y);
	float dark = 1.0 - smoothstep(0.15, 0.45, luma);
	hair_mask *= dark;

	// Hair highlight along strand direction
	float hair_strand = sin(UV.x*80.0 + UV.y*20.0)*0.5 + 0.5;
	float hair_shine = pow(hair_strand, 4.0) * hair_highlight;
	vec3 hair_color = mix(skin_tone, vec3(.55,.32,.18), hair_mask*0.3);
	hair_color += vec3(.85,.65,.35) * hair_shine * hair_mask;

	// Gold elements (high saturation yellow)
	float gold_mask = smoothstep(0.4, 0.7, paint.r) * smoothstep(0.3, 0.6, paint.g) * (1.0 - smoothstep(0.3, 0.5, paint.b));
	gold_mask *= (1.0 - skin_mask) * (1.0 - hair_mask);

	// Fabric (dress/cloak) - purple tones
	float fabric_mask = smoothstep(0.3, 0.6, paint.b) * (1.0 - skin_mask) * (1.0 - hair_mask) * (1.0 - gold_mask);

	// Combine
	vec3 final_color = skin_tone;
	final_color = mix(final_color, hair_color, hair_mask);
	final_color = mix(final_color, vec3(.95,.75,.25), gold_mask*0.6);
	final_color = mix(final_color, paint, fabric_mask*0.8);

	// Rim lighting
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	vec3 rim_color = mix(vec3(.9,.7,.5), vec3(.6,.4,.8), UV.y);

	// Bind-space portrait coordinates follow the head even across UV seams.
	vec2 face = COLOR.rg - vec2(0.5);
	float front = smoothstep(0.125, 0.16, COLOR.b) * (1.0 - smoothstep(0.22, 0.245, COLOR.b));
	float portrait_light = front * (1.0 - smoothstep(0.11, 0.17, length(face)));
	vec2 eye = (face - vec2(sign(face.x) * 0.076, 0.0)) / vec2(0.035, 0.032);
	float radius = length(eye);
	float mask = (1.0 - smoothstep(0.87, 1.1, radius)) * front;
	vec3 iris = mix(vec3(0.09,0.44,0.32),vec3(0.016,0.059,0.068),smoothstep(-0.9,0.5,eye.y));
	iris *= smoothstep(0.40,0.54,radius) * (1.0 - smoothstep(0.71,0.92,radius));
	iris += vec3(0.012,0.007,0.018);
	float glint = 1.0 - smoothstep(0.10,0.26,length(eye - vec2(-0.29,0.32)));
	glint += 0.56 * (1.0 - smoothstep(0.04,0.14,length(eye - vec2(0.35,-0.36))));
	final_color = mix(final_color, paint, portrait_light);
	final_color = mix(final_color, iris, mask);
	ALBEDO = final_color * 0.78;
	EMISSION = rim_color * rim * rim_intensity * 0.3 + final_color * portrait_light * 0.32
		+ mask * (iris * 0.32 + vec3(glint));
	ROUGHNESS = mix(0.85, 0.35, gold_mask);
	ROUGHNESS = mix(ROUGHNESS, 0.92, hair_mask);
	ROUGHNESS = mix(ROUGHNESS, 0.65, fabric_mask);
	SPECULAR = mix(0.15, specular_power, gold_mask);
	METALLIC = gold_mask * 0.7;
}
