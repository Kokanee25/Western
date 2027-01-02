#version 450
// Lighting 07. One work group per visible receiver. No offline light inputs.
#ifdef TEMPORAL_RAYS
#define LANES 16
#else
#define LANES 64
#endif
layout(local_size_x=LANES) in;
struct Sample { vec4 position; vec4 normal; vec4 probe; vec4 result; };
layout(set=0,binding=0,std430) buffer Points { Sample points[]; };
struct Solid { vec4 center; vec4 halfSize; vec4 rotation; };
layout(set=0,binding=1,std430) readonly buffer Parts { Solid parts[]; };
// CSR offsets followed by indices. Cells only accelerate exact intersections.
layout(set=0,binding=2,std430) readonly buffer Bins { int bins[]; };
layout(set=0,binding=3,std430) readonly buffer Occupancy { uint cells[]; };
#ifdef ADAPTIVE
layout(set=0,binding=4,std430) buffer Dependencies { uint touched[]; };
#endif
layout(push_constant,std430) uniform Input {
    vec4 sun;
    vec4 energy;
    ivec4 params; // first site, site count, voxel control, batches of 64
} pc;
#ifdef ADAPTIVE
void remember(int site,int tag){
    if(tag<0) return;
#ifdef MEMBER_BITS
    int slot=(tag>>5)*pc.params.y+site;
#else
    int slot=site*32+(tag>>5);
#endif
    atomicOr(touched[slot],1u<<uint(tag&31));
}
#endif
const vec3 paint[6]=vec3[](vec3(0),vec3(.46,.265,.14),vec3(.37,.22,.12),
    vec3(.20,.11,.065),vec3(.32,.29,.26),vec3(.39,.085,.05));
const ivec3 size=ivec3(57,48,84);
vec3 rotateQ(vec4 q,vec3 v){
    return v+2.*cross(q.xyz,cross(q.xyz,v)+q.w*v);
}
vec3 inverseDir(vec3 d){
    return mix(vec3(-1.),vec3(1.),greaterThanEqual(d,vec3(0)))/max(abs(d),vec3(1e-9));
}
int minAxis(vec3 v){
    int k=v.x<v.y?0:1;
    return v.z<v[k]?2:k;
}
// The starting points are inside the padded index. A ray starting inside
// a second, overlapping solid is blocked, including when tracing a shadow.
int castRay(vec3 origin,vec3 d,bool shadow,out vec3 hit,out vec3 n,out int tag){
    tag=-1;
    bool voxel=pc.params.z!=0;
    ivec3 dims=voxel?ivec3(130,100,220):size;
    float scale=voxel?10.:3.;
    vec3 local=(origin+(voxel?vec3(0):vec3(3)))*scale;
    ivec3 p=ivec3(floor(local)),stepDir=ivec3(sign(d));
    vec3 stride=abs(inverseDir(d))/scale;
    vec3 t=mix(fract(local),1.-fract(local),step(vec3(0),d))*stride;
    int material=0;
    float best=1.e30;
    hit=origin;
    n=vec3(0);
    for(int iter=0;iter<455;iter++){
        if(any(lessThan(p,ivec3(0)))||any(greaterThanEqual(p,dims))) return 0;
        int cell=p.x+dims.x*(p.y+dims.y*p.z);
        int k=minAxis(t);
        if(!voxel){
            int end=bins[cell+1];
            for(int j=bins[cell];j<end;j++){
                Solid b=parts[bins[j]];
                vec4 invQ=b.rotation*vec4(-1,-1,-1,1);
                vec3 o=rotateQ(invQ,origin-b.center.xyz);
                vec3 inv=inverseDir(rotateQ(invQ,d));
                vec3 a=(-b.halfSize.xyz-o)*inv, z=(b.halfSize.xyz-o)*inv;
                vec3 nearT=min(a,z),farT=max(a,z);
                int axis=minAxis(-nearT);
                float enter=nearT[axis];
                if(enter>=best || farT[minAxis(farT)]<max(enter,0.)) continue;
                tag=int(b.center.w);
                if(shadow || enter<0.) return -1;
                vec3 side=vec3(0);
                side[axis]=-sign(inv[axis]);
                n=rotateQ(b.rotation,side);
                best=enter;
                material=int(b.halfSize.w);
            }
            if(best<=t[k]){
                hit=origin+best*d+.0001*n;
                return material;
            }
        }
        // The voxel control skips the receiver's starting cell, as in
        // the original grid tracer. Its first hit uses a voxel face normal.
        float distance=t[k];
        p[k]+=stepDir[k];
        t[k]+=stride[k];
        if(voxel && p[k]>=0 && p[k]<dims[k]){
            uint m=cells[p.x+dims.x*(p.y+dims.y*p.z)];
            if(m!=0u){
                n[k]=-float(stepDir[k]);
                hit=origin+distance*d+.0002*n;
                return int(m);
            }
        }
    }
    return -1;
}
shared vec3 sums[LANES];
void main(){
    int site=pc.params.x+int(gl_WorkGroupID.x),lane=int(gl_LocalInvocationID.x);
    if(site>=pc.params.y) return;
    vec4 receiver=points[site].position;
    if(receiver.w==0.) return;
    vec3 n=points[site].normal.xyz;
    vec3 u=normalize(cross(abs(n.y)<.95?vec3(0,1,0):vec3(1,0,0),n));
    vec3 v=cross(n,u),sum=vec3(0);
    // Rotate a stratified disk independently at each site. The Rust control
    // uses two shifted Halton sequences and an independent BVH traversal.
    float spin=fract(float((site*7919)%65521)/65521.);
    float offset=.5;
#ifdef TEMPORAL_RAYS
    // Change both coordinates. Sparse hits should not stay locked to a ring.
    float phase=float(pc.params.w%4096);
    spin=fract(spin+.754877666*phase);
    offset=fract(.5+.569840296*phase);
#ifdef COLD_ONLY
    int count=64;
#elif defined(ADAPTIVE)
    int count=points[site].probe.w==0.?64:LANES;
#else
    int count=LANES;
#endif
#else
    int count=LANES*pc.params.w;
#endif
    for(int i=lane;i<count;i+=LANES){
        float r=(float(i)+offset)/float(count);
        float phi=6.28318530718*fract(spin+float(i)*.61803398875);
        vec3 d=sqrt(r)*(cos(phi)*u+sin(phi)*v)+sqrt(1.-r)*n;
        vec3 hit,face,unused0,unused1;
        int tag;
        int m=castRay(receiver.xyz+.012*n,d,false,hit,face,tag);
#ifdef ADAPTIVE
        remember(site,tag);
#endif
        float cosine=dot(face,pc.sun.xyz);
        if(m>0 && cosine>0.){
            if(castRay(hit,pc.sun.xyz,true,unused0,unused1,tag)==0) sum+=paint[m]*cosine;
#ifdef ADAPTIVE
            remember(site,tag);
#endif
        }
    }
    sums[lane]=sum;
    barrier();
    for(int s=LANES/2;s>0;s>>=1){
        if(lane<s) sums[lane]+=sums[lane+s];
        barrier();
    }
    if(lane==0) points[site].result=vec4(pc.energy.rgb*sums[0]/float(count),float(count));
}
