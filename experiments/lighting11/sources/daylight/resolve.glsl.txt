#version 450
// Forward+ opaque, linear HDR. One invocation per pixel. No neighbouring
// colour reads, no intermediate screen copy and no temporal history.
layout(local_size_x=8,local_size_y=8) in;
layout(set=0,binding=0,rgba16f) uniform image2D scene;
layout(set=0,binding=1) uniform sampler2D depth_tex;
layout(set=0,binding=2) uniform sampler2D normals;
struct Probe { vec4 sky; vec4 bounce; vec4 moment; };
layout(set=0,binding=3,std430) readonly buffer Field { Probe probes[]; };
#ifdef SUN_RETURN
struct Sun { vec4 face[6]; };
layout(set=0,binding=4,std430) readonly buffer Solar { Sun sunField[]; };
// One diagnostic point per 8 x 8 tile. Only the offline control reads traced.
struct Sample { vec4 position; vec4 normal; vec4 estimate; vec4 traced; };
layout(set=0,binding=5,std430) buffer Checks { Sample samples[]; };
layout(set=0,binding=6,std430) readonly buffer Materials { uint cells[]; };
vec3 readSun(int index,vec3 n){
    return n.x*n.x*sunField[index].face[n.x<0.?1:0].rgb+
           n.y*n.y*sunField[index].face[n.y<0.?3:2].rgb+
           n.z*n.z*sunField[index].face[n.z<0.?5:4].rgb;
}
// Neighbouring depth layers must not spill across chair or window edges.
vec3 reference(ivec2 at,ivec2 dims,vec3 x,vec3 n){
    vec3 sum=vec3(0.);
    float confidence=0.;
    for(int j=-1;j<=1;j++) for(int i=-1;i<=1;i++){
        ivec2 t=at/8+ivec2(i,j);
        if(any(lessThan(t,ivec2(0)))||any(greaterThanEqual(t,dims))) continue;
        Sample a=samples[t.x+dims.x*t.y];
        if(a.position.w<.5) continue;
        vec3 delta=a.position.xyz-x;
        vec2 px=vec2(t*8+4-at);
        float w=exp(-dot(px,px)*.018-dot(delta,delta)*8.-abs(dot(n,delta))*30.);
        w*=smoothstep(.65,.98,dot(n,a.normal.xyz));
        sum+=a.traced.rgb*w;
        confidence+=w;
    }
    return sum/max(.025,confidence);
}
vec3 receiver(vec3 x,vec3 n){
    ivec3 p=clamp(ivec3(floor((x-.04*n)*10.)),ivec3(0),ivec3(129,99,219));
    uint m=cells[p.x+130*(p.y+100*p.z)];
    const vec3 tint[6]=vec3[](vec3(.31,.20,.13),vec3(.46,.265,.14),vec3(.37,.22,.12),
        vec3(.20,.11,.065),vec3(.32,.29,.26),vec3(.39,.085,.05));
    return tint[m];
}
#endif
layout(push_constant,std430) uniform Camera {
    mat4 local_from_eye;
    vec4 lens; // tan half FOV x and y, near, far
    vec4 detail; // x enables local visibility on the new diffuse contribution
} camera;

// Horizon test in eye space. Stable sample directions, with a radius
// in metres. Reject silhouettes with no nearby surface behind the edge.
float visibility(ivec2 at, ivec2 size, vec3 eye, vec3 normal) {
    const float radius=.32;
    vec4 k=camera.lens;
    float pixels=clamp(radius*float(size.y)/(-2.*eye.z*k.y),2.,54.);
    float occ=0.;
    for(int i=0;i<12;i++) {
        float a=2.39996323*float(i);
        ivec2 q=at+ivec2(round(vec2(cos(a),sin(a))*pixels*(float(i)+1.)/12.));
        if(any(lessThan(q,ivec2(0)))||any(greaterThanEqual(q,size))) continue;
        float raw=texelFetch(depth_tex,q,0).r;
        float z=k.z*k.w/(k.z+raw*(k.w-k.z));
        vec2 uv=(vec2(q)+.5)/vec2(size)*2.-1.;
        vec3 delta=z*vec3(uv.x*k.x,-uv.y*k.y,-1.)-eye;
        float dist=length(delta);
        float cosine=dot(normal,delta)/max(.002,dist);
        occ+=max(0.,cosine-.08)*(1.-smoothstep(.04,radius,dist));
    }
    return 1.-min(.72,occ*.22);
}

void main() {
    ivec2 at=ivec2(gl_GlobalInvocationID.xy), size=imageSize(scene);
    if(any(greaterThanEqual(at,size))) return;
#ifdef SUN_RETURN
    int mode=int(camera.detail.y);
    if(mode==0) return;
    bool record=(mode==2 || mode==5) && all(equal(at%8,ivec2(4)));
    if(mode==5 && !record) return;
    int index=at.x/8+size.x/8*(at.y/8);
    if(record) samples[index]=Sample(vec4(0),vec4(0),vec4(0),vec4(0));
    vec3 sun=vec3(0.);
    float sw=0.;
#endif
    float raw=texelFetch(depth_tex,at,0).r;
    if(raw<=0.) return;
    vec2 xy=(vec2(at)+.5)/vec2(size)*2.-1.;
    vec4 k=camera.lens;
    float z=k.z*k.w/(k.z+raw*(k.w-k.z));
    vec3 eye=z*vec3(xy.x*k.x,-xy.y*k.y,-1.);
    vec3 x=(camera.local_from_eye*vec4(eye,1.)).xyz;
    if(any(lessThan(x,vec3(0)))||any(greaterThanEqual(x,vec3(13.,10.,22.)))) return;
    vec3 vn=texelFetch(normals,at,0).xyz*2.-1.;
    if(dot(vn,vn)<.1) return;
    vec3 n=normalize(mat3(camera.local_from_eye)*vn);
#ifdef SUN_RETURN
    // Receiver extraction only. Run before tracing, without touching HDR.
    if(mode==5){
        samples[index]=Sample(vec4(x,1.),vec4(n,0.),vec4(0.),vec4(0.));
        return;
    }
#endif
    vec3 coord=(x+.16*n)*2.-.5, f=fract(coord);
    ivec3 p=ivec3(floor(coord));
    vec3 light=vec3(0);
    float weight=0.;
    for(int i=0;i<8;i++) {
        ivec3 corner=ivec3(i&1,(i>>1)&1,(i>>2)&1);
        ivec3 q=p+corner;
        if(any(lessThan(q,ivec3(0)))||any(greaterThanEqual(q,ivec3(26,20,44)))) continue;
        Probe sample_p=probes[q.x+26*(q.y+20*q.z)];
        if(sample_p.sky.w<.99) continue;
        vec3 w=mix(1.-f,f,vec3(corner));
        float facing=dot(n,(vec3(q)+.5)*.5-x);
        float v=w.x*w.y*w.z*smoothstep(-.08,.14,facing);
#ifdef SUN_RETURN
        // Reject probes hidden behind occupied cells partway to the receiver.
        vec3 from=x+.105*n;
        vec3 dest=(vec3(q)+.5)*.5;
        float pass=v;
        for(int j=1;j<=6 && pass>0.;j++){
            ivec3 a=clamp(ivec3(floor(mix(from,dest,float(j)/7.)*10.)),ivec3(0),ivec3(129,99,219));
            if(cells[a.x+130*(a.y+100*a.z)]!=0u) pass=0.;
        }
        sun+=pass*readSun(q.x+26*(q.y+20*q.z),n);
        sw+=pass;
#endif
        float lobe=dot(n,sample_p.moment.xyz)/max(.015,sample_p.moment.w);
        light+=v*(sample_p.sky.xyz+sample_p.bounce.xyz)*clamp(1.+1.45*lobe,.12,2.45);
        weight+=v;
    }
#ifdef SUN_RETURN
    sun/=max(sw,.05);
    if(record) samples[index]=Sample(vec4(x,1.),vec4(n,sw),vec4(sun,0.),vec4(0.));
    if(mode==3 || mode==4) sun=reference(at,size/8,x,n);
    if(weight<.0001) weight=.0001;
#else
    if(weight<.0001) return;
#endif
    // Running average while the live gate refills the eight probe batches.
    light*=max(camera.detail.z,1.);
    light/=weight;
    vec4 c=imageLoad(scene,at);
    // Approximate diffuse relighting. Forward+ does not supply a separate
    // diffuse albedo here. Protect bright sources and retain the HDR alpha.
    float lum=dot(c.rgb,vec3(.2126,.7152,.0722));
    float mask=(1.-smoothstep(.32,1.4,lum))*smoothstep(0.,.20,weight);
    vec3 gain=vec3(.70)+2.9*light/(vec3(.105)+light);
    if(camera.detail.x>0.) {
        vec3 edge=min(x,vec3(13.,10.,22.)-x);
        mask*=smoothstep(0.,.32,min(edge.x,min(edge.y,edge.z)));
        gain=mix(vec3(.70),gain,visibility(at,size,eye,normalize(vn)));
    }
    vec3 result=c.rgb*mix(vec3(1.),gain,mask);
#ifdef SUN_RETURN
    if(mode>=2) result+=receiver(x,n)*sun;
#endif
    imageStore(scene,at,vec4(result,c.a));
}
