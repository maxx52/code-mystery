shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

void vertex() {
	// Keep the falloff facing the viewer and just clear of the glass.
	vec3 center = (MODELVIEW_MATRIX * vec4(0.0,0.0,0.0,1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(center + vec3(VERTEX.xy,0.34),1.0);
}

void fragment() {
	vec2 d = abs(UV*2.0 - 1.0);
	float r = length(d);
	float rays = exp(-48.0*min(d.x,d.y)-4.5*r);
	ALBEDO = vec3(1.0,0.49,0.15);
	ALPHA = (0.53*exp(-4.3*r)+0.29*rays)*(1.0-smoothstep(0.65,1.0,r));
}
