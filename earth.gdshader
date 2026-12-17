shader_type canvas_item;
uniform sampler2D atlas : filter_linear, repeat_enable;
uniform float clock;
uniform bool planar;
uniform bool politics;
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D states : filter_nearest, repeat_disable;
uniform int overlay_mode;
uniform sampler2D activity : filter_linear, repeat_disable;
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
	if(planar && overlay_mode > 0){
		float value=texture(activity,UV).r;
		vec3 low=overlay_mode==1?vec3(.04,.6,.96):vec3(1.,.55,.08);
		vec3 high=overlay_mode==1?vec3(.12,1.,.67):vec3(1.,.05,.19);
		float sweep=exp(-55.*abs(fract(UV.x-clock*.085)-.5));
		rgb*=.58;
		rgb+=mix(low,high,value)*sqrt(value)*(.35+land*.52+dots*.3+.08*sin(clock*3.));
		rgb+=low*sweep*(.08+.3*value);
	}
	if(planar && politics && land>.1){
		float id=texture(cells,UV).r;
		vec4 state=texture(states,vec2((id*255.+.5)/30.,.5));
		vec2 d=vec2(1./448.,1./216.);
		float border=step(.002,max(abs(id-texture(cells,UV+vec2(d.x,0.)).r),abs(id-texture(cells,UV+vec2(0.,d.y)).r)));
		float pulse=.5+.5*sin(clock*2.5-UV.x*33.-UV.y*23.);
		if(state.a<.5){
			float stripe=step(.76,fract((UV.x*2.+UV.y)*42.-clock*.35));
			rgb=rgb*.17+state.rgb*(stripe*.35+.14+.07*pulse);
		}
		rgb+=state.rgb*border*(.27+.36*pulse);
	}
	if(!planar){
		rgb+=col*(.42*pow(1.-z,3.)+.62*smoothstep(.98,1.,r));
	}
	COLOR=vec4(rgb,planar?1.:1.-smoothstep(.995,1.,r));
}
