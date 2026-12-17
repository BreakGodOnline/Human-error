shader_type canvas_item;
uniform sampler2D atlas : filter_linear, repeat_enable;
uniform float progress;
uniform int scene;
uniform vec3 tint;

float noise_at(vec2 p){
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

void fragment(){
	float t=progress;
	vec2 p=(UV-vec2(.5,.415))*vec2(1.77778,1.);
	vec3 col=vec3(.006,.012,.04);
	for(int i=0;i<3;i++){
		vec2 field=p*(96.+float(i)*42.-t*18.);
		float star=noise_at(floor(field));
		col+=smoothstep(.973,1.,star)*(1.-smoothstep(.01,.15,length(fract(field)-.5)))*vec3(.6,.78,1.);
	}
	float radius=mix(.43,.23,smoothstep(0.,.91,t));
	vec2 q=p/radius;
	float r=length(q);
	float z=sqrt(max(0.,1.-r*r));
	vec2 coord=vec2(.51+atan(q.x,z)/TAU+t*.15,.5+asin(clamp(q.y,-1.,1.))/PI);
	float land=texture(atlas,coord).r;
	float city=noise_at(floor(coord*vec2(900.,450.)));
	float edge=pow(1.-z,3.);
	vec3 normal=vec3(q,z);
	float light=clamp(dot(normal,normalize(vec3(-.7,-.6,-.6+t*1.4))),0.,1.);
	vec3 globe=vec3(.008,.022,.058)+tint*(.06+.55*light)*(.32+land*.68);
	globe+=land*step(.88,city)*(1.-light)*tint*.78;
	globe+=edge*tint*.74;
	float atmosphere=exp(-13.*abs(1.-r));
	col+=tint*(.56*atmosphere+.09*exp(-r*.9));
	float mask=1.-smoothstep(.993,1.,r);
	if(scene==0 || scene==-1 || scene==4){
		// Sunrise crosses the limb as the camera pulls away.
		vec2 sun=p-vec2(-.1,radius*(-.6-.88*t));
		float flare=exp(-abs(sun.y)*220.-abs(sun.x)*6.);
		col+=vec3(1.,.84,.55)*(.016/(length(sun)+.008)+flare*.84);
		globe+=vec3(1.,.75,.34)*exp(-length(sun)*13.)*edge;
		if(scene==-1){
			float band=exp(-abs(q.y+1.2-t*2.5)*28.);
			globe+=tint*band*(.26+land);
			globe*=smoothstep(.02,.27,t);
		}
	}else if(scene==1 || scene==5 || scene==7){
		// A growing lattice follows parallels and meridians.
		vec2 grid=fract(coord*vec2(36.,18.));
		float wire=step(.942,max(grid.x,grid.y));
		globe+=wire*tint*smoothstep(0.,.18,t-.55*coord.y)*.7;
	}else if(scene==2 || scene==6){
		float scan=1.22-t*2.44;
		globe=mix(globe,vec3(.16,.05,.005)+tint*land*.72,step(scan,q.y));
		globe+=tint*exp(-abs(q.y-scan)*60.);
	}else{
		float fragments=noise_at(floor(p*vec2(92.,115.)));
		float cut=smoothstep(.24,.92,t);
		globe*=1.-smoothstep(fragments,fragments+.11,cut*1.16);
		col*=1.-cut*.88;
	}
	col=mix(col,globe,mask);
	col*=1.-smoothstep(.57,.88,UV.y);
	col*=.94+.06*sin(UV.y*1580.);
	COLOR=vec4(col,1.);
}
