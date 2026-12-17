shader_type canvas_item;
uniform sampler2D atlas : filter_linear, repeat_enable;
uniform vec3 axis;
uniform float clock;

void fragment(){
	vec2 p=(UV-.5)*vec2(775.,540.)/(240.*axis.z);
	float r=length(p);
	float z=sqrt(max(0.,1.-r*r));
	float y=p.y*cos(axis.y)-z*sin(axis.y);
	float depth=z*cos(axis.y)+p.y*sin(axis.y);
	vec2 uv=vec2(.5+(atan(p.x,depth)+axis.x)/TAU,.5+asin(clamp(y,-1.,1.))/PI);
	float land=texture(atlas,uv).r;
	float grid=step(.984,max(fract(uv.x*24.),fract(uv.y*12.)));
	float sun=max(0.,dot(vec3(p,z),normalize(vec3(-.8,-.4,.42))));
	float rim=pow(1.-z,3.);
	vec3 ice=vec3(.06,.78,1.);
	vec3 sea=vec3(.009,.03,.11)+vec3(.06,.17,.34)*sun;
	vec3 world=mix(sea,mix(vec3(.09,.12,.35),ice,sun),land);
	world+=ice*(grid*.13+rim*.54+.055*exp(-160.*abs(p.y-sin(clock*.5))));
	vec3 sky=vec3(.015,.04,.09)+ice*.35*exp(-18.*abs(r-1.));
	COLOR=vec4(mix(world,sky,smoothstep(.995,1.,r)),1.);
}
