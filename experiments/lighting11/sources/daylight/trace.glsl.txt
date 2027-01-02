#version 450
// One workgroup per room probe. One invocation traces a sky path with
// up to one diffuse reflection. Coordinates are in 10 cm building cells.
layout(local_size_x=64) in;
layout(set=0,binding=0,std430) readonly buffer Grid { uint cells[]; };
struct Probe { vec4 sky; vec4 bounce; vec4 moment; };
layout(set=0,binding=1,std430) buffer Field { Probe probes[]; };
layout(set=0,binding=2,std430) buffer Paths { uvec4 visited[]; };
#ifdef SUN_RETURN
// Six clamped cosine lobes. The receiver interpolates along its normal.
struct Sun { vec4 face[6]; };
layout(set=0,binding=3,std430) buffer Solar { Sun sunField[]; };
shared vec3 solar[6][64];
#endif
#ifdef MATERIAL_RECEIVERS
// Four planes, each containing 44 stacked XY slices in building space.
layout(set=0,binding=3,rgba16f) uniform image2D atlas;
shared vec4 directMoment[64];
#endif
layout(push_constant,std430) uniform Batch {
    int pass; int passes; ivec2 pad;
    ivec4 lo; // w = generation, zero disables tracking
    ivec4 hi; // exclusive, w = incremental
#ifdef SUN_RETURN
    vec4 toSun;
    vec4 sunlight;
#endif
} batch;
// Both segments are monotone on each axis. Their endpoints and the
// origin bound all cells consulted, including the terminating occluder.
shared int low[3], high[3], skip;
uint packCell(ivec3 p) { return uint(p.x|(p.y<<8)|(p.z<<16)); }
ivec3 unpackCell(uint v) { return ivec3(uvec3(v,v>>8,v>>16)&255u); }
void visit(ivec3 p) {
    if(batch.lo.w==0) return;
    for(int i=0;i<3;i++) {
        atomicMin(low[i],p[i]);
        atomicMax(high[i],p[i]);
    }
}
const ivec3 size=ivec3(130,100,220);
int index3(ivec3 p) { return p.x+130*(p.y+100*p.z); }
bool outside(ivec3 p) { return any(lessThan(p,ivec3(0))) || any(greaterThanEqual(p,size)); }
const vec3 paint[6]=vec3[](vec3(0),vec3(.46,.265,.14),vec3(.37,.22,.12),
    vec3(.20,.11,.065),vec3(.32,.29,.26),vec3(.39,.085,.05));

// Walk from face to face, retaining the entry normal and empty side of a hit.
uint trace_grid(vec3 o, vec3 d, out vec3 hit, out vec3 n) {
    ivec3 p=ivec3(floor(o));
    vec3 inv=1.0/max(abs(d),vec3(1e-7));
    vec3 edge=mix(fract(o),1.0-fract(o),step(vec3(0),d))*inv;
    ivec3 advance=ivec3(sign(d));
    for(int i=0;i<452;i++) {
        int k=edge.x<edge.y ? 0:1;
        k=edge.z<edge[k] ? 2:k;
        float t=edge[k];
        p[k]+=advance[k];
        if(outside(p)) {
            visit(clamp(p,ivec3(0),size-1));
            return 0u;
        }
        uint m=cells[index3(p)];
        if(m!=0u) {
            visit(p);
            n=vec3(0);
            n[k]=-float(advance[k]);
            hit=o+t*d+n*.002;
            return m;
        }
        edge[k]+=inv[k];
    }
    // The sum of the grid dimensions bounds a ray. Fail closed on overflow.
    hit=o;
    n=-d;
    return 3u;
}
vec3 exterior(vec3 d) {
    // Sky and ground proxies, no solar disk. Godot retains the actual sun.
    return mix(vec3(.32,.24,.17),vec3(.77,.88,1.0),smoothstep(-.25,.22,d.y))*(.85+.45*max(d.y,0.));
}
vec3 sphere(float v,float u) {
    float y=2.*v-1.;
    float r=sqrt(max(0.,1.-y*y)), a=6.2831853*u;
    return vec3(cos(a)*r,y,sin(a)*r);
}
shared vec4 incoming[64], reflected[64], direction[64];
void main() {
    ivec3 p=ivec3(gl_WorkGroupID);
    int id=p.x+26*(p.y+20*p.z);
    int lane=int(gl_LocalInvocationID.x);
    ivec3 cell=p*5+ivec3(2);
    if(batch.lo.w!=0) {
        if(lane==0) {
            skip=0;
            if(batch.hi.w!=0) {
                uvec2 box=visited[id].xy;
                if(any(lessThan(unpackCell(box.y),batch.lo.xyz)) ||
                   any(greaterThanEqual(unpackCell(box.x),batch.hi.xyz))) skip=1;
            }
            for(int i=0;i<3;i++) low[i]=high[i]=cell[i];
        }
        barrier();
        if(skip!=0) return;
    }
    if(cells[index3(cell)]!=0u) {
        if(lane==0) probes[id]=Probe(vec4(0),vec4(0),vec4(0));
#ifdef SUN_RETURN
        if(lane==0) for(int k=0;k<6;k++) sunField[id].face[k]=vec4(0);
#endif
#ifdef MATERIAL_RECEIVERS
        if(lane==0) for(int i=0;i<4;i++) imageStore(atlas,ivec2(p.x,p.y+20*p.z+880*i),vec4(0));
#endif
        if(lane==0 && batch.lo.w!=0)
            visited[id]=uvec4(packCell(cell),packCell(cell),uint(batch.lo.w),0u);
        return;
    }
    int j=batch.pass*64+lane;
    float total=float(64*batch.passes);
    float rotation=fract(float((id*7919)%65521)/65521.);
    vec3 d=sphere((float(j)+.5)/total,fract(rotation+.61803399*float(j)));
    vec3 hit,n,unused0,unused1;
    uint m=trace_grid(vec3(cell)+.5,d,hit,n);
    vec3 sky=vec3(0), indirect=vec3(0);
#ifdef SUN_RETURN
    vec3 reflectedSun=vec3(0);
#endif
    if(m==0u) sky=exterior(d);
    else {
        // Adding a uniform sphere direction to the face normal gives a
        // cosine-weighted hemisphere direction after normalization.
        vec3 u=sphere(fract(.5+rotation+.75487766*float(j)),fract(.37+rotation+.56984029*float(j)));
        vec3 r=normalize(n+u);
        visit(ivec3(floor(hit)));
        if(trace_grid(hit,r,unused0,unused1)==0u) indirect=paint[m]*exterior(r);
#ifdef SUN_RETURN
        // Only a hit can return solar radiance. Direct sun stays in Godot.
        float cosine=dot(n,batch.toSun.xyz);
        if(cosine>0. && trace_grid(hit,batch.toSun.xyz,unused0,unused1)==0u)
            reflectedSun=paint[m]*batch.sunlight.rgb*cosine;
#endif
    }
#ifdef SUN_RETURN
    // Uniform sphere pdf = 1/(4 pi). Diffuse response divides by pi.
    for(int axis=0;axis<3;axis++){
        solar[2*axis][lane]=reflectedSun*(4.*max(0.,d[axis]));
        solar[2*axis+1][lane]=reflectedSun*(4.*max(0.,-d[axis]));
    }
#endif
    incoming[lane]=vec4(sky,1.);
    reflected[lane]=vec4(indirect,m==0u ? 1.:0.);
#ifdef MATERIAL_RECEIVERS
    directMoment[lane]=vec4(d,1.)*dot(sky,vec3(.2126,.7152,.0722));
#endif
    direction[lane]=vec4(d,1.)*dot(sky+indirect,vec3(.2126,.7152,.0722));
    barrier();
    for(int s=32;s>=1;s/=2) {
        if(lane<s) {
            incoming[lane]+=incoming[lane+s];
            reflected[lane]+=reflected[lane+s];
#ifdef MATERIAL_RECEIVERS
            directMoment[lane]+=directMoment[lane+s];
#endif
            direction[lane]+=direction[lane+s];
#ifdef SUN_RETURN
            for(int k=0;k<6;k++) solar[k][lane]+=solar[k][lane+s];
#endif
        }
        barrier();
    }
    if(lane==0) {
        Probe q=Probe(incoming[0]/total,reflected[0]/total,direction[0]/total);
        if(batch.pass>0) {
            q.sky+=probes[id].sky;
            q.bounce+=probes[id].bounce;
            q.moment+=probes[id].moment;
        }
        probes[id]=q;
#ifdef SUN_RETURN
        for(int k=0;k<6;k++){
            vec4 v=vec4(solar[k][0]/total,0.);
            if(batch.pass>0) v+=sunField[id].face[k];
            sunField[id].face[k]=v;
        }
#endif
#ifdef MATERIAL_RECEIVERS
        ivec2 uv=ivec2(p.x,p.y+20*p.z);
        vec4 skyMoment=directMoment[0]/total;
        if(batch.pass>0) skyMoment+=imageLoad(atlas,uv+ivec2(0,1760));
        imageStore(atlas,uv,q.sky);
        imageStore(atlas,uv+ivec2(0,880),q.bounce);
        imageStore(atlas,uv+ivec2(0,1760),skyMoment);
        imageStore(atlas,uv+ivec2(0,2640),q.moment-skyMoment);
#endif
        if(batch.lo.w!=0) {
            visited[id]=uvec4(packCell(ivec3(low[0],low[1],low[2])),
                packCell(ivec3(high[0],high[1],high[2])),uint(batch.lo.w),0u);
        }
    }
}
