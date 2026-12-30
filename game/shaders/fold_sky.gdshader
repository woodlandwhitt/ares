shader_type sky;
render_mode disable_fog;
uniform mat3 attitude;
uniform vec3 sun;
uniform float fold = 0.;
uniform float ninth = 0.;
uniform float clock = 0.;
float hash(vec3 p) {
	p=fract(p*vec3(0.1031,0.11369,0.13787));
	p+=dot(p,p.yzx+19.19);
	return fract((p.x+p.y)*p.z);
}
float grain(vec3 p) {
	vec3 a=floor(p);
	vec3 f=smoothstep(vec3(0.),vec3(1.),fract(p));
	return mix(mix(mix(hash(a),hash(a+vec3(1,0,0)),f.x),mix(hash(a+vec3(0,1,0)),hash(a+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash(a+vec3(0,0,1)),hash(a+vec3(1,0,1)),f.x),mix(hash(a+vec3(0,1,1)),hash(a+vec3(1,1,1)),f.x),f.y),f.z);
}
float stars(vec3 d, float m) {
	vec3 cell=d*m;
	float h=hash(floor(cell));
	float r=length(fract(cell)-0.5);
	return smoothstep(.957,.999,h)*(1.-smoothstep(.032,.18,r));
}
void sky() {
	vec3 d=attitude*EYEDIR;
	float band=exp(-abs(d.y+.24*d.x+.12)*6.);
	float gas=grain(d*5.)*.59+grain(d*17.)*.34+grain(d*43.)*.12;
	vec3 c=vec3(.0015,.003,.013)+band*pow(gas,3.)*mix(vec3(.11,.32,.61),vec3(.55,.19,.36),grain(d*3.));
	c+=vec3(.68,.84,1.)*(5.*stars(d,76.)+1.4*stars(d,144.));
	float g=max(0.,dot(d,normalize(sun)));
	c+=vec3(1.,.85,.66)*(pow(g,44.)*.17+pow(g,1200.)*3.+smoothstep(.99972,.99984,g)*21.);
	c+=ninth*vec3(.03,.085,.27)*gas;
	if (fold>0.) {
		float r=length(EYEDIR.xy)+.0001;
		float a=atan(EYEDIR.y,EYEDIR.x+.00001);
		float z=.45/r-clock*1.68;
		float w=a+.64/r-clock*.35;
		float rays=.5+.5*sin(w*27.+sin(5.*w)+.89*sin(z*4.));
		float rib=pow(.5+.5*cos(18.*z+sin(w*4.)),7.);
		float glow=pow(rays,4.)+.62*rib+.17;
		float edge=smoothstep(.03,.25,r);
		vec3 light=mix(vec3(.17,.27,.83),vec3(.22,1.25,1.79),rays);
		c=mix(c,edge*(light*glow+vec3(.95,.4,.14)*exp(-abs(r-.181)*32.)),fold);
	}
	COLOR=c;
}
