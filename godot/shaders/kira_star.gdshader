shader_type spatial;
render_mode cull_disabled;
uniform sampler2D portrait : source_color, filter_linear_mipmap_anisotropic;
void fragment(){
	vec3 paint = texture(portrait,UV).rgb;
	float luma = dot(paint,vec3(.3,.6,.1));
	float neutral = 1.0-smoothstep(.03,.24,(max(paint.r,max(paint.g,paint.b))-min(paint.r,min(paint.g,paint.b)))/max(.001,luma));
	paint=mix(paint,vec3(.78,.32,.21)*luma,neutral*UV2.x);
	paint=mix(paint,vec3(.48,.22,.18)*luma,neutral*UV2.y);
	float edge=pow(1.0-abs(dot(NORMAL,VIEW)),3.);
	ALBEDO=paint*.74;
	EMISSION=paint*.67+edge*vec3(.048,.019,.012);
	ROUGHNESS=.88;
	SPECULAR=.12;
}
