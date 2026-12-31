shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform sampler2D coast : filter_linear_mipmap,repeat_enable;
uniform sampler2D ripple : hint_normal, filter_linear_mipmap,repeat_enable;
uniform vec3 sun;
uniform vec3 pads[8];
uniform mat3 focus;
uniform float altitude;
uniform float time_;
uniform vec3 foot;              // where your boots are, from somewhere a whole number of kilometres off: out here a texture runs out of decimal places
varying vec3 p;
varying vec3 w;
varying float h;
varying float swell;
const float R=128000.;

// Same field as quiet_side.gd, including the dry shelves and harbour basins.
float relief(vec3 n, vec3 a){
	float shelf=sin(9.3*n.x+3.8*n.z)+.82*cos(11.6*n.y-4.7*n.x)+.63*sin(16.7*n.z-7.2*n.y);
	float ridges=sin(.0011*a.x-.0008*a.z)*cos(.0014*a.y+.00065*a.z);
	float y=shelf*147.+69.*ridges+23.*sin(.003*a.y+.002*a.x-.0023*a.z);
	y+=4.8*sin(.018*a.x+.014*a.y)*sin(.021*a.z-.015*a.y);
	y+=.66*cos(.108*a.y+.096*a.z)*sin(.125*a.x-.082*a.z);
	for(int i=0;i<8;i++){
		if(i!=3){
			float d=distance(n,pads[i])*R;
			y=mix(i<3 ? -16. : 6.,y,smoothstep(125.,3500.,d));
		}
	}
	return y;
}
void vertex(){
	// Concentrate the sphere's latitude rings under the observer. No tile
	// swaps at the poles, and the closest triangles stay boot sized.
	float v=acos(clamp(NORMAL.y,-1.,1.))/PI;
	float k=mix(.00045,.36,smoothstep(0.,24000.,altitude));
	float a=PI*mix(pow(v,3.83),v,k);
	vec2 d=length(NORMAL.xz)<.0001 ? vec2(1.,0.) : normalize(NORMAL.xz);
	vec3 n=normalize(focus*vec3(d.x*sin(a),cos(a),d.y*sin(a)));
	p=n*R;
	// measured from the boots out, so the little triangles there keep their places after the decimal point
	w=focus*(R*vec3(d.x*sin(a),-2.*sin(a*.5)*sin(a*.5),d.y*sin(a)))+foot;
	h=relief(n,p);
	swell=.16*sin(dot(p,vec3(.111,.083,.032))+time_*1.2)+.1*cos(dot(p,vec3(.064,-.12,.11))+time_*.92);
	VERTEX=p+n*max(h,swell);
	NORMAL=n;
}
void fragment(){
	vec3 l=normalize((VIEW_MATRIX*vec4(sun,0.)).xyz);
	vec3 base=normalize(p);
	vec3 weight=pow(abs(base),vec3(4.));
	weight/=dot(weight,vec3(1.));
	vec2 t=vec2(.019,.036)*time_*(1.-smoothstep(.0,.45,h));
	// Two sizes that both fit a kilometre exactly. Blending the coordinate itself smears the shoreline.
	float dry=smoothstep(.0,.6,h);
	vec2 a=mix(texture(ripple,w.yz*.043+t).rg,texture(ripple,w.yz*.39).rg,dry)-.5;
	vec2 b=mix(texture(ripple,w.zx*.043-t).rg,texture(ripple,w.zx*.39).rg,dry)-.5;
	vec2 c=mix(texture(ripple,w.xy*.043+t.yx).rg,texture(ripple,w.xy*.39).rg,dry)-.5;
	vec3 chop=vec3(0.,a)*weight.x+vec3(b.y,0.,b.x)*weight.y+vec3(c,0.)*weight.z;
	float close=1.-smoothstep(85.,800.,length(VERTEX));
	vec3 n=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(base+chop*.78*close,0.)).xyz);
	float level=texture(coast,base.xz*3.2+base.y).r;
	float lit=dot(NORMAL,l);
	float day=smoothstep(-.27,.71,lit);
	float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.1);
	float spec=max(0.,dot(reflect(-l,n),VIEW));
	vec3 water=mix(vec3(.004,.027,.094),vec3(.013,.31,.32),.25*level+.75*smoothstep(-49.,0.,h));
	water+=vec3(.36,.68,.77)*smoothstep(.2,.45,swell+length(chop)*.45)*close;
	water*=.23+day*1.04;
	water+=(1.-day)*close*vec3(.026,.43,.42)*smoothstep(.19,.51,swell+length(chop)*.46);
	water+=mix(vec3(.021,.061,.19),vec3(.29,.7,1.),day)*rim;
	water+=vec3(1.,.72,.51)*(.21*pow(spec,25.)+1.9*pow(spec,194.))*day;
	vec3 slope=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(dot(slope,NORMAL)<0.) slope=-slope;
	slope=normalize(mix(NORMAL,slope,smoothstep(14.,90.,length(VERTEX))));      // the triangles underfoot are too thin to have an opinion
	float snow=max(smoothstep(.73,.83,abs(base.y)),smoothstep(270.,383.,h));
	vec3 grass=mix(vec3(.17,.065,.21),vec3(.13,.32,.088),smoothstep(-.16,.04,lit));
	vec3 land=mix(vec3(.65,.41,.21),grass,smoothstep(.1,4.3,h));
	land=mix(land,vec3(.39,.25,.15),smoothstep(114.,269.,h)*.84);
	land=mix(land,vec3(.61,.84,.95),snow);
	float grain=dot(chop,vec3(.76,.92,.83));
	float pattern=sin(.099*p.x+.058*p.y)*sin(.083*p.z-.037*p.x);
	// up close: what's growing, in clumps, and the bare ground between them
	float near_=1.-smoothstep(9.,46.,length(VERTEX));
	vec2 o=mix(mix(w.yz,w.zx,step(weight.x,weight.y)),w.xy,step(max(weight.x,weight.y),weight.z));
	float clump=texture(coast,o*.031).g*.6+texture(coast,o*.127+.3).g*.4;
	vec2 blade=texture(ripple,o*vec2(1.71,.83)).rg-.5;
	float turf=clamp(.5+blade.x*1.7+blade.y*.6,0.,1.);
	land=mix(land,land*mix(.52,1.38,turf),near_*(1.-snow*.72));
	land=mix(land,mix(land*vec3(.74,.62,.52)+vec3(.02,.012,.004),land*vec3(1.05,1.12,.90),smoothstep(.30,.52,clump)),(1.-snow)*close*.72);
	land=mix(land,land*vec3(.80,.90,1.06),snow*smoothstep(.42,.28,clump)*.5);
	land*=.66+.33*level+close*(.11*pattern+grain);
	land*=(.31+.21*day+.62*max(dot(normalize(slope+(n-NORMAL)*.9),l),0.));
	land+=vec3(.26,.42,.58)*rim*(.08+.40*day);
	ALBEDO=mix(water,land,smoothstep(-.21,.37,h));
}
