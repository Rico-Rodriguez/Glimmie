#include <metal_stdlib>
using namespace metal;

// Geometry and lighting share the same deformed surface. Coordinates
// are in UIKit points except for the local artwork UV and normalized depth.
struct Params {
    float4 placement;    // artwork center and dimensions
    float4 basis;        // local X and Y axes
    float4 camera;       // drawable points and viewing direction
    float4 finger;       // local UV, indentation, free height
};
struct Pixel {
    float4 position [[position]];
    float2 uv;
};
constexpr sampler bilinear(coord::normalized, address::clamp_to_edge, filter::linear);
float dome(texture2d<float> elevation, float2 uv, constant Params &p) {
    float z=elevation.sample(bilinear,uv,level(0)).r;
    float2 v=uv-p.finger.xy;
    return z*(1.0-p.finger.z*exp(-dot(v,v)*22.0));
}
vertex Pixel vinylVertex(uint index [[vertex_id]],constant Params &p [[buffer(0)]],
                         texture2d<float> elevation [[texture(0)]]) {
    float2 uv=float2(index%65,index/65)/64.0;
    float depth=dome(elevation,uv,p);
    float2 center=p.placement.xy;
    float2 size=p.placement.zw;
    float2 local=(uv-0.5)*size;
    float height=depth*p.finger.w;
    float2 radial=uv-p.finger.xy;
    float pull=p.finger.z*exp(-dot(radial,radial)*20.0);
    local+=size*radial*0.145*pull*depth;
    float2 xy=center+p.basis.xy*local.x+p.basis.zw*local.y;
    xy+=height*(p.camera.zw+0.26*(uv-0.5));
    Pixel out;
    out.uv=uv;
    out.position=float4((xy/p.camera.xy*2.0-1.0)*float2(1,-1),0.88-depth*0.74,1);
    return out;
}
fragment float4 vinylFragment(Pixel in [[stage_in]],constant Params &p [[buffer(0)]],
                              texture2d<float> elevation [[texture(0)]],
                              texture2d<float> ink [[texture(1)]]) {
    float2 uv=in.uv;
    float4 art=ink.sample(bilinear,uv);
    if(art.a<0.035) discard_fragment();
    float z=dome(elevation,uv,p);
    float2 dx=float2(0.011,0);
    float2 dy=dx.yx;
    float2 grad=float2(dome(elevation,uv+dx,p)-dome(elevation,uv-dx,p),
                       dome(elevation,uv+dy,p)-dome(elevation,uv-dy,p));
    grad*=p.finger.w/(0.022*p.placement.zw);
    grad-=0.43*(uv-0.5)*z;
    float3 n=normalize(float3(-p.basis.xy*grad.x-p.basis.zw*grad.y,1));
    float3 eye=normalize(float3(p.camera.zw,1));
    float3 key=normalize(float3(-0.53,-0.72,1.0));
    float3 h=normalize(key+eye);
    float3 reflected=reflect(-eye,n);
    // Warm key, broad overhead softbox and a thin cool rim on the far edge.
    float shine=pow(saturate(dot(n,h)),62.0);
    float stripe=reflected.x+0.38*reflected.y+0.26;
    float soft=exp(-stripe*stripe*96.0)*smoothstep(-0.09,0.56,-reflected.y);
    float edge=pow(1.0-saturate(dot(n,eye)),2.0);
    float light=0.80+0.25*saturate(dot(n,key))+0.035*z;
    float3 color=art.rgb*light;
    color+=art.a*(float3(1.0,0.97,0.85)*(0.58*shine+0.29*soft)
          +float3(0.60,0.83,1.0)*edge*0.52);
    return float4(min(color,art.aaa),art.a);
}
// A continuous foil ribbon. X runs along the sealed edge. The distance
// behind the moving tear determines the free section's curl and sheen.
struct FoilVertex {
    float4 position [[position]];
    float2 uv;
    float fold;
    float freeEdge;
};
vertex FoilVertex foilVertex(uint index [[vertex_id]], constant float4 *args [[buffer(0)]]) {
    float t=float(index/2)/192.0;
    float row=float(index%2);
    float progress=args[0].x;
    bool right=args[0].y>0.5;
    float side=right ? -1.0:1.0;
    float bend=args[0].z;
    float width=args[1].x, height=args[1].y;
    float x=right ? 1.0-t:t;
    float dist=max(progress-t,0.0);
    float u=dist/max(0.001,progress);
    float envelope=dist*dist/(dist+0.066);
    float a=bend*(0.73+0.14*sin(6.283*u+progress*2.0));
    float fold=(1.0-exp(-dist*18.0))*a;
    float lift=envelope*a*(1.0-0.27*u);
    float shift=envelope*(0.25*a*a+0.04*u);
    float seed=floor(x*192.0+0.5);
    float fringe=sin(seed*13.7)*0.88+sin(seed*2.31)*0.53;
    float edge=0.135*height+fringe+0.85;
    float2 point=float2(width*(x+side*shift),args[1].z+row*edge-width*lift);
    point.x+=side*fold*edge*0.35*(1.0-row);
    FoilVertex out;
    out.position=float4(point/float2(width,args[1].w)*float2(2,-2)+float2(-1,1),0.5,1);
    out.uv=float2(x,row*edge/height);
    out.fold=fold;
    out.freeEdge=u;
    return out;
}
fragment float4 foilFragment(FoilVertex v [[stage_in]],texture2d<float> paper [[texture(0)]]) {
    float4 col=paper.sample(bilinear,v.uv);
    float shine=sin(v.fold*8.0+v.freeEdge*5.3);
    float k=smoothstep(0.0,0.08,v.freeEdge);
    col.rgb*=1.0-0.27*k*saturate(-shine);
    col.rgb+=col.a*float3(0.94,0.97,1.0)*k*0.43*pow(saturate(shine),4.0);
    return float4(min(col.rgb,col.aaa),col.a);
}
