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