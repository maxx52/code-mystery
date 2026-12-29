shader_type spatial;
render_mode cull_disabled;
uniform bool cloak;
void vertex(){
	float w=UV.y*UV.y;
	VERTEX.z -= w*(.028+.026*sin(TIME*2.7+UV.x*11.0))*(cloak?1.0:.24);
}
float stitch(float d){
	return 1.0-smoothstep(.002,.006+fwidth(d)*.48,abs(d));
}
float star(vec2 p){
	return 1.0-smoothstep(.88,1.05,sqrt(abs(p.x))+sqrt(abs(p.y)));
}
void fragment(){
	vec2 p=UV;
	float x=abs(p.x-.5);
	float hem=1.0-p.y;
	float border=cloak?min(hem,(.5-x)*2.5):hem;
	float gold=max(stitch(border-.019),stitch(border-.055));
	float wave=sin(p.x*75.398);
	gold=max(gold,stitch(hem-.135-.043*wave));
	gold=max(gold,star(vec2((fract(p.x*12.0)-.5)*2.6,(hem-.134)*11.0)));
	vec2 q=vec2((p.x-.5)*(cloak?2.1:3.1),p.y);
	for(int i=0;i<6;i++){
		float t=float(i);
		vec2 a=vec2(.105*sin(t*4.3),.15+.107*t);
		vec2 b=vec2(.105*sin((t+1.0)*4.3),.257+.107*t);
		vec2 d=b-a;
		if(i<5){
			float dist=length(q-a-d*clamp(dot(q-a,d)/dot(d,d),0.,1.));
			gold=max(gold,.72*(1.-smoothstep(.001,.005,dist)));
		}
		gold=max(gold,star((q-a)/(i==5?.128:.053)));
	}
	vec2 cell=p*vec2(34.,14.);
	float seed=fract(sin(dot(floor(cell),vec2(51.7,91.3)))*1531.);
	gold=max(gold,step(.86,seed)*(1.-smoothstep(.03,.13,length(fract(cell)-.5))));
	vec3 velvet=mix(vec3(.042,.009,.138),vec3(.195,.035,.34),p.y);
	if(!cloak)velvet*=vec3(1.38,1.08,1.26);
	ALBEDO=mix(velvet,vec3(1.,.61,.14),gold);
	EMISSION=ALBEDO*(.19+.45*gold);
	ROUGHNESS=.72-.36*gold;
}
