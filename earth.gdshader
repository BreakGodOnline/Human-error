shader_type canvas_item;
uniform sampler2D atlas : filter_linear, repeat_enable;
uniform float clock;
uniform bool planar;
uniform vec3 accent = vec3(0.1,0.89,1.0);
void fragment(){
	vec2 p = (UV-.5)*2.;
	float r=length(p);
	float z=sqrt(max(0.,1.-r*r));
	vec2 uv=planar? vec2(UV.x,.034+UV.y*.8) : vec2(.54+atan(p.x,z)/TAU+clock*.008,.5+asin(clamp(p.y,-1.,1.))/PI);
	vec2 grid=uv*(planar?vec2(320.,160.):vec2(440.,220.));
	float land=texture(atlas,(floor(grid)+.5)/(planar?vec2(320.,160.):vec2(440.,220.))).r;
	float dots=1.-smoothstep(.22,.49,length(fract(grid)-.5));
	float line=step(.974,max(fract(uv.x*24.),fract(uv.y*12.)));
	vec3 col=mix(accent,vec3(.43,.2,1.),smoothstep(-.5,.9,p.x+p.y*.6));
	vec3 rgb=vec3(.012,.035,.09)+col*(line*.12+land*(.14+dots*(planar?.43:.85))+.04);
	if(!planar){
		rgb+=col*(.42*pow(1.-z,3.)+.62*smoothstep(.98,1.,r));
	}
	COLOR=vec4(rgb,planar?1.:1.-smoothstep(.995,1.,r));
}
