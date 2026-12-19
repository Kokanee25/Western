shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wool : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 dye : source_color;
uniform float nap;
uniform float time_s;
uniform vec3 right_shoulder;
uniform vec3 left_shoulder;
uniform vec3 right_elbow;
uniform vec3 left_elbow;
uniform vec3 right_wrist;
uniform vec3 left_wrist;
uniform vec3 right_tip;
uniform vec3 left_tip;
uniform vec3 pin;
uniform vec3 tail;
uniform mat4 upper_r;
uniform mat4 lower_r;
uniform mat4 upper_l;
uniform mat4 lower_l;
uniform mat4 body_pose;
varying vec3 position_view;
varying float occlusion;

vec3 sleeve_axis(vec3 s,vec3 e,vec3 w,vec3 h,float u){
	return u<.43?mix(s,e,u/.43):(u<.85?mix(e,w,(u-.43)/.42):mix(w,h,(u-.85)/.15));
}

void vertex(){
	vec3 v=VERTEX;
	float t=time_s;
	float side=v.x>0.?1.:-1.;
	float arm=UV2.x;
	float lower=UV2.y;
	vec3 s=side>0.?right_shoulder:left_shoulder;
	vec3 e=side>0.?right_elbow:left_elbow;
	vec3 w=side>0.?right_wrist:left_wrist;
	vec3 h=side>0.?right_tip:left_tip;
	vec3 upper=((side>0.?upper_r:upper_l)*vec4(v,1.)).xyz;
	vec3 fore=((side>0.?lower_r:lower_l)*vec4(v,1.)).xyz;
	vec3 body=(body_pose*vec4(v,1.)).xyz;
	float high=smoothstep(.89,1.48,v.y);
	float front=smoothstep(.025,.197,-v.z);
	float open=smoothstep(.84,1.91,t);
	float drop=smoothstep(1.96+.11*side,3.59+.13*side,t);
	float slide=side<0.?smoothstep(3.08,4.12,t):smoothstep(4.23,5.21,t);
	float free=side<0.?smoothstep(3.85,4.42,t):smoothstep(4.95,5.40,t);
	float swing=smoothstep(4.69,5.36,t);
	float a=abs(v.x);
	float u=clamp((1.408-v.y)/.59,0.,1.);
	float xside=smoothstep(.055,.224,a);
	float lapel=(1.-xside)*front;
	body.x+=side*open*front*(.109+.032*high)*(1.-.72*xside);
	body.z-=open*front*(.032+.028*high)+.013*sin(20.*v.y+t*4.)*lapel*open;
	body.y+=.032*open*front*high;
	vec3 bent=mix(upper,fore,lower);
	// Follow the sliding cuffs along the posed arm, then past the fingertips.
	float travel=mix(u*.84,mix(.31,.87,u),drop);
	travel=mix(travel,.92+.145*u,slide);
	vec3 axis=sleeve_axis(s,e,w,h,travel);
	vec3 tangent=normalize(sleeve_axis(s,e,w,h,travel+.045)-sleeve_axis(s,e,w,h,travel-.045));
	vec3 binormal=normalize(cross(tangent,vec3(0.,0.,-1.)));
	vec3 radial=(v.x-side*(.174+.035*u))*binormal+(v.z-.015)*cross(tangent,binormal);
	vec3 tube=axis+radial*(1.-.22*slide)+.006*sin(u*30.+t*5.)*normalize(radial+vec3(.001));
	bent=mix(bent,tube,smoothstep(.0,.65,drop));
	// Front edges swing around the flanks to meet the dropping back panel.
	float flank=max(front,smoothstep(.018,.198,a));
	float wrap=side*max(front,smoothstep(.0,.166,a));
	vec3 rear=vec3(wrap*(.048+.139*flank),.647+.477*high,.338+.43*v.z);
	rear.y-=.086*(1.-flank);
	rear.z+=.028*sin(41.*v.x+v.y*5.+t*1.9)+.022*sin(27.*v.x-t*3.);
	rear.x+=.31*v.x*(1.-front);
	rear.y+=.043*sin(12.*v.x+1.7*t)+.05*wrap;
	rear.z+=.035*sin(17.*v.x+8.*v.y+t*2.);
	rear=mix(rear,mix(e,w,.36+slide*.57)+vec3(.44*(v.x-side*.19),-.26*(1.-high),v.z*.48),high*flank*.81);
	vec3 back=mix(body,rear,drop);
	back.x+=side*(.172*front+.097*xside)*sin(3.141593*drop);
	back.z+=.092*(1.-front)*sin(3.141593*drop);
	// Once the wearer's left hand is out, the empty sleeve hangs by the right wrist.
	vec3 loose=mix(right_tip,pin,smoothstep(4.24,4.81,t))+vec3(-.123+.5*(v.x+.21),-.192-.34*u,.064+.43*v.z);
	loose.x+=.053*sin(4.5*t+u*2.);
	if(side<0.){
		bent=mix(bent,loose,free);
		back=mix(back,loose+vec3(.06,-.055,.02),free*flank*.76);
	}
	vec3 p=mix(back,bent,arm);
	// Draw the right cuff into the other hand. Use the cut of the original
	// panels to distribute the hanging wool across a gravity-driven axis.
	float lengthwise=mix(.39+.45*(1.-high)-.42*v.x+.071*sin(v.z*10.),side>0.?.33*(1.-u):.68+.29*u,arm);
	float d=clamp(lengthwise,0.,1.);
	// The original cuff is above the wrist joint in the rest mesh.
	// Transfer it first so the wool cannot drift off the gripping hand.
	float grip=(side>0.?1.:0.)*smoothstep(.56,.93,arm)*smoothstep(.68,.884,u);
	d*=1.-grip;
	vec3 hanging=mix(pin,tail,d);
	hanging.x+=.082*sin(d*3.14159)*sin(5.*t-3.*d);
	float folds=sin(47.*v.x+7.*v.y)*.019+.009*sin(53.*v.z+14.*v.y);
	hanging+=vec3( .57*v.x+folds,.033*sin(11.*v.z),.52*v.z+folds)*smoothstep(0.,.26,d);
	// Fold the sleeve as a tube down from the fingers. Move a wide
	// band with the hand so the closed cuff keeps a visible cross section.
	float grab=smoothstep(4.43,4.98,t);
	float gather=arm*(side>0.?1.:0.)*smoothstep(.22,.69,u);
	float roll=smoothstep(0.,.084,d);
	vec3 edge=vec3(v.x-.205,0.,v.z-.012);
	hanging+=gather*edge*(.21+.46*roll);
	hanging.y-=.034*gather*roll;
	p=mix(p,hanging,max(swing,max(grip*grab,gather*grab)));
	p+=grip*grab*vec3(0.,.006,.0);
	p.y=max(.018,p.y);
	VERTEX=p;
	position_view=(MODELVIEW_MATRIX*vec4(p,1.)).xyz;
	occlusion=.91+.09*sin(4.*v.y+v.z*7.);
}
void fragment(){
	vec3 n=normalize(cross(dFdx(position_view),dFdy(position_view)));
	if(dot(n,VIEW)<0.) n=-n;
	NORMAL=n;
	vec3 col=texture(wool,UV).rgb*dye.rgb;
	ALBEDO=col*occlusion*vec3(1.26,1.19,1.12);
	ROUGHNESS=nap;
	SPECULAR=.26;
}
