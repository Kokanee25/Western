#version 450
// Light history only. Building-space points are stationary within one epoch.
// Positions and normals are retained so an old silhouette cannot win by depth alone.
layout(local_size_x=8,local_size_y=8) in;
struct Point { vec4 p; vec4 n; vec4 raw; vec4 light; };
layout(set=0,binding=0,std430) buffer Current { Point points[]; };
layout(set=0,binding=1,std430) readonly buffer Last { Point previous[]; };
layout(set=0,binding=2,std430) buffer History { Point nextFrame[]; };
#ifdef ADAPTIVE
#ifndef PATH_WORDS
#define PATH_WORDS 32
#endif
// Use a transposed table for full member sets so adjacent threads copy
// adjacent words. Retain the original layout for Lighting 09 replays.
int address(int site,int word,int count){
#ifdef MEMBER_BITS
    return word*count+site;
#else
    return site*PATH_WORDS+word;
#endif
}
layout(set=0,binding=3,std430) readonly buffer PriorPaths { uint prior[]; };
layout(set=0,binding=4,std430) buffer Paths { uint touched[]; };
layout(set=0,binding=5,std430) readonly buffer Damage { uint removed[]; };
#endif
layout(push_constant,std430) uniform View {
    mat4 oldLocalFromEye;
    vec4 lens;
    ivec4 config; // dimensions, has previous, spatial pass
} view;

int correspondence(Point p,ivec2 dims){
    if(view.config.z==0) return -1;
    vec3 eye=transpose(mat3(view.oldLocalFromEye))*(p.p.xyz-view.oldLocalFromEye[3].xyz);
    if(-eye.z<view.lens.z || -eye.z>view.lens.w) return -1;
    vec2 uv=.5+.5*vec2(eye.x,-eye.y)/(-eye.z*view.lens.xy);
    if(any(lessThan(uv,vec2(0)))||any(greaterThanEqual(uv,vec2(1)))) return -1;
    vec2 site=uv*vec2(dims)-vec2(4.5/8.);
    ivec2 center=ivec2(round(site));
    float radius=clamp(-eye.z*2.*view.lens.y/float(dims.y)*1.4,.035,.18);
    int winner=-1;
    float best=1e5;
    for(int j=-1;j<=1;j++) for(int i=-1;i<=1;i++){
        ivec2 q=center+ivec2(i,j);
        if(any(lessThan(q,ivec2(0)))||any(greaterThanEqual(q,dims))) continue;
        int at=q.x+q.y*dims.x;
        Point old=previous[at];
        if(old.p.w==0. || dot(p.n.xyz,old.n.xyz)<.94) continue;
        vec3 delta=old.p.xyz-p.p.xyz;
        float plane=max(abs(dot(delta,p.n.xyz)),abs(dot(delta,old.n.xyz)));
        if(plane>.014 || dot(delta,delta)>radius*radius) continue;
        vec2 px=vec2(q)-site;
        float cost=dot(px,px)+dot(delta,delta)/(radius*radius)+plane*30.;
        if(cost<best){ best=cost; winner=at; }
    }
    return winner;
}
void main(){
    ivec2 q=ivec2(gl_GlobalInvocationID.xy),dims=view.config.xy;
    if(any(greaterThanEqual(q,dims))) return;
    int idx=q.x+dims.x*q.y;
#ifdef ADAPTIVE
    // Classify before tracing. Retain the union for the entire history chain.
    // A tag collision can discard a good sample, never hide a recorded hit.
    if(view.config.w==2){
        Point p=points[idx];
        int id=p.p.w==0.?-1:correspondence(p,dims);
        int count=dims.x*dims.y;
        int rejected=-1;
        if(view.config.z==2 && id>=0){
            uint overlap=0u;
            for(int j=0;j<PATH_WORDS;j++) overlap|=prior[address(id,j,count)]&removed[j];
            if(overlap!=0u){rejected=id;id=-1;}
        }
        for(int j=0;j<PATH_WORDS;j++)
            touched[address(idx,j,count)]=id<0?0u:prior[address(id,j,count)];
        points[idx].raw.w=float(id+1);
        points[idx].n.w=float(rejected+1);
        return;
    }
#endif
    if(view.config.w==0){
        Point p=points[idx];
        if(p.p.w==0.){nextFrame[idx]=p;return;}
#ifdef ADAPTIVE
        int id=int(p.raw.w)-1;
#else
        int id=correspondence(p,dims);
#endif
        p.raw=vec4(p.light.rgb,float(id+1));
        p.light.a=1.;
        if(id>=0){
            vec4 old=previous[id].light;
            float age=min(old.a+1.,8.);
            p.light=vec4(mix(old.rgb,p.light.rgb,1./age),age);
        }
        nextFrame[idx]=p;
        return;
    }
    // Filter only the display estimate. Never feed a spatially blurred result back.
    Point p=nextFrame[idx];
    if(p.p.w==0.) return;
    vec3 sum=vec3(0);
    float weight=0.;
    for(int j=-2;j<=2;j++) for(int i=-2;i<=2;i++){
        ivec2 t=q+ivec2(i,j);
        if(any(lessThan(t,ivec2(0)))||any(greaterThanEqual(t,dims))) continue;
        Point a=nextFrame[t.x+t.y*dims.x];
        if(a.p.w==0.) continue;
        vec3 delta=a.p.xyz-p.p.xyz;
        float plane=max(abs(dot(delta,p.n.xyz)),abs(dot(delta,a.n.xyz)));
        if(plane>.016) continue;
        float w=smoothstep(.9,.995,dot(p.n.xyz,a.n.xyz))*
            exp(-float(i*i+j*j)*.32-dot(delta,delta)*18.-plane*65.);
        sum+=a.light.rgb*w;
        weight+=w;
    }
#ifdef COLD_ONLY
    float rays=64.;
#else
    float rays=16.;
#endif
#ifdef ADAPTIVE
    if(p.raw.w==0.) rays=64.;
#endif
    points[idx]=Point(p.p,vec4(p.n.xyz,p.light.a),p.raw,vec4(sum/max(weight,1e-6),rays));
}
