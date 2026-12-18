extends RefCounted
# Materials for the isolated review. Time is supplied by the host.
const MIRROR = """
shader_type spatial;
uniform float fog;
uniform float worn;
float hash(vec2 p){return fract(sin(dot(p,vec2(47.1,27.7)))*1835.23);}
float dust(vec2 p){
 vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
 vec2 p=UV;
 float edge=min(min(p.x,1.-p.x),min(p.y,1.-p.y)*1.9);
 float n=dust(p*78.)*.7+dust(p*23.)*.3;
 float stains=smoothstep(.34,.6,n-edge*8.)*worn;
 float swipe=pow(abs(sin(380.*length(p-vec2(-.3,1.6))+2.*dust(p*2.))),10.)*.13*smoothstep(.28,.7,n);
 float finger=0.;
 for(int i=0;i<3;i++){
  vec2 q=(p-vec2(.939-float(i)*.037,.54+float(i)*.012))*vec2(1.,2.1);
  q.y+=i==1?.006:-.001;
  q.x+=q.y*(.42-.24*float(i))+3.*q.y*q.y;
  float r=length(q*vec2(1.+.1*float(i),.78));
  float ridges=sin(4280.*(r+.002*dust(175.*q)+q.y*.17));
  float mask=(1.-smoothstep(.005,.022,r))*smoothstep(.17,.68,dust(95.*q+float(i)*2.));
  finger+=mask*(.58+.28*ridges)*(.34-.07*float(i));
 }
 float mist=clamp(fog*(.72+dust(p*6.)*.36+dust(p*56.)*.18),0.,1.);
 ALBEDO=mix(mix(vec3(.58,.65,.61),vec3(.77,.8,.77),mist),vec3(.12,.078,.048),stains);
 ROUGHNESS=clamp(.064+swipe*.46+finger+mist*.83+stains*.51,.04,1.);
 METALLIC=(1.-mist*.83)*(1.-stains*.9);
 vec2 ray=reflect(-VIEW,NORMAL).xy;
 float pane=(1.-smoothstep(.146,.19,abs(ray.x+.16)))*(1.-smoothstep(.25,.28,abs(ray.y-.05)));
 pane*=smoothstep(.001,.012,abs(ray.x+.16))*smoothstep(.004,.018,abs(ray.y-.04));
 EMISSION=(1.-stains)*(1.-mist)*vec3(.86,.895,.87)*(.14*pane+.036+swipe*.24+finger*.19);
}
"""
const BEADS = """
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float elapsed;
void fragment(){
 vec2 c=UV*vec2(108.,10.);
 float seed=fract(sin(dot(floor(c),vec2(61.1,14.7)))*1494.123);
 vec2 p=fract(c)-vec2(.5,0.);
 float t=fract(elapsed*(.035+.16*seed)+seed);
 p.y-=.08+.81*t*t;
 p.x+=sin((p.y+t)*17.+seed*19.)*.053;
 float r=length(p*vec2(1.,4.9));
 float a=(1.-smoothstep(.072,.12,r))*.93;
 float wet=(1.-smoothstep(.003,.058,abs(p.x)))*step(p.y,.0)*smoothstep(-.54,.0,p.y)*.55;
 ALBEDO=mix(vec3(.11,.081,.053),vec3(.88,.84,.66),smoothstep(.015,.036,-p.x-p.y*2.));
 ALPHA=(a+wet)*smoothstep(.34,.72,seed)*sin(t*3.14159);
}
"""
const VAPOUR = """
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float elapsed;
uniform float seed;
uniform float heat;
void fragment(){
 vec2 p=UV; float h=1.-p.y; float t=elapsed+seed;
 float c=sin(h*6.-t*.9)*.06+sin(h*13.-t*1.6)*.035;
 float d=p.x-.5+c;
 float swirl=.48+.24*sin(25.*p.x+t*2.+3.*cos(8.*h-t))+.21*sin(13.*h-3.*t+2.*cos(42.*d+t));
 ALBEDO=vec3(.89,.86,.78);
 ALPHA=heat*swirl*.23*exp(-d*d*24.)*smoothstep(0.,.1,h)*(1.-smoothstep(.16,.98,h));
}
"""
const WATER = """
shader_type spatial;
uniform float elapsed;
void fragment(){
 vec2 p=UV*vec2(4.,1.);
 float t=elapsed;
 float w=sin(p.x*17.+t)*cos(p.y*28.+t*.71)+.5*sin(length(p-vec2(3.58,.5))*66.-t*3.);
 NORMAL_MAP=vec3(.5+.025*w,.5+.032*sin(30.*p.y+t*1.2),.98);
 ALBEDO=vec3(.156,.234,.212);
 ROUGHNESS=.17;METALLIC=.25;ALPHA=.82; EMISSION=vec3(.025,.039,.035);
}
"""
static func material(code:String) -> ShaderMaterial:
 var m=ShaderMaterial.new()
 var s=Shader.new()
 s.code=code
 m.shader=s
 return m
static func tick_sound(salt:int,metal:bool)->AudioStreamWAV:
 var rate=22050
 var stream=AudioStreamWAV.new()
 stream.format=AudioStreamWAV.FORMAT_16_BITS
 stream.mix_rate=rate
 var rng=RandomNumberGenerator.new()
 rng.seed=salt
 var count=5400 if metal else 1850
 var data=PackedByteArray()
 data.resize(2*count)
 for i in count:
  var t=float(i)/rate
  var a=rng.randf_range(-1,1)*exp(-t*735.)
  if metal:
   a+=exp(-t*28.)*(sin(16052.*t)+.41*sin(22967.*t)+.18*sin(6671.*t))*.32
  else:
   a+=exp(-t*209.)*.48*sin(14130.*t)+exp(-t*89.)*.29*sin(2285.*t)
  data.encode_s16(i*2,int(a*12800))
 stream.data=data
 return stream
