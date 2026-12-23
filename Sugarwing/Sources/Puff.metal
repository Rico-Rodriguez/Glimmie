#include <metal_stdlib>
using namespace metal;

// Geometry and lighting share the same deformed surface. Coordinates
// are in UIKit points except for the local artwork UV and normalized depth.
struct Params {
    float4 placement;    // artwork center and dimensions
    float4 basis;        // local X and Y axes
    float4 camera;       // drawable points and viewing direction
    float4 finger;       // local UV, indentation, free height
    float4 finish;       // foil ink, lift, screen offset
};
struct Pixel {
    float4 position [[position]];
    float2 uv;
};
constexpr sampler bilinear(coord::normalized, address::clamp_to_edge, filter::linear);
float dome(texture2d<float> elevation, float2 uv, constant Params &p) {
    float z=elevation.sample(bilinear,uv,level(0)).r;
    float2 v=uv-p.finger.xy;
    // Keep the contact patch roughly fingertip-sized across the different
    // print scales. The displaced rim rises a little around the dimple.
    float size=clamp(p.placement.z/96.0,0.72,1.8);
    float r2=dot(v,v)*size*size;
    float dent=exp(-r2*22.0);
    float shoulder=exp(-r2*9.0)-dent;
    return z*(1.0-p.finger.z*(dent-0.22*shoulder));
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
    float sizeFactor=clamp(size.x/96.0,0.72,1.8);
    float pull=p.finger.z*exp(-dot(radial,radial)*20.0*sizeFactor*sizeFactor);
    local+=size*radial*0.145*pull*depth;
    float2 xy=center+p.basis.xy*local.x+p.basis.zw*local.y;
    // Keep the welded edge pinned. Light can travel much farther than
    // the print itself when the phone tilts.
    xy+=height*(0.54*p.camera.zw+0.18*(uv-0.5));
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
    float shell=elevation.sample(bilinear,uv).r;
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
    float nh=saturate(dot(n,h));
    float shine=pow(nh,235.0);
    float stripe=reflected.x+0.38*reflected.y+0.26;
    float soft=exp(-stripe*stripe*96.0)*smoothstep(-0.09,0.56,-reflected.y);
    float edge=pow(1.0-saturate(dot(n,eye)),2.0);
    float rim=smoothstep(0.04,0.23,shell)*(1.0-smoothstep(0.24,0.50,shell));
    float seam=1.0-smoothstep(0.02,0.24,shell);
    float compression=saturate(shell-z);
    // The cast edge collapses when pressed onto the liner. Retain a
    // narrow reflection on the inward-facing side of the curved weld.
    float ambientShadow=(0.055+0.12*p.finish.y)*seam+0.09*compression;
    float light=0.80+0.195*saturate(dot(n,key))+0.022*z-ambientShadow;
    float3 color=art.rgb*light;
    float bar=reflected.x-0.23*reflected.y-0.52;
    float ribbon=exp(-bar*bar*340.0)*smoothstep(0.35,0.95,n.z);
    float3 warm=float3(1.0,0.965,0.86);
    float3 sky=float3(0.69,0.86,1.0);
    // The whole table reflects one long window. A narrow second pane
    // tracks the rolled edge and separates clear vinyl from printed ink.
    float window=dot(reflected.xy,float2(0.85,-0.52))+dot(p.finish.zw,float2(0.14,0.07));
    float rail=window+0.34;
    float pane=exp(-rail*rail*740.0)+0.32*exp(-powr(abs(rail+0.074),2.0)*410.0);
    float fresnel=0.035+0.965*edge*edge;
    float contact=1.0-0.62*compression;
    float glaze=contact*smoothstep(0.015,0.25,shell);
    // Roll off the clear coat over light inks so the bright window
    // stays defined as it crosses pale cheeks and fine line work.
    float3 base=color;
    float lip=exp(-powr(abs(shell-0.27),2.0)*215.0);
    float catchLight=smoothstep(0.18,0.82,dot(n,normalize(float3(-0.72,-0.62,0.16)+0.35*eye)));
    color+=art.a*contact*lip*catchLight*sky*0.29;
    color+=art.a*glaze*(warm*pane*(0.21+0.18*rim)+sky*fresnel*0.26);
    color+=art.a*contact*(warm*(0.54*shine+0.105*pow(nh,15.0)+0.20*soft)
          +sky*(0.37*edge+0.17*ribbon+0.19*rim*saturate(n.y+0.46)));
    // Preserve pigment on the resting print. A lifted or pressed
    // surface still catches the full window as its normal changes.
    // Keep dark outlines crisp. The strongest glint belongs to the
    // domed interior, where a small specular streak follows the tilt.
    float3 gloss=(color-base)*mix(0.25,0.77,saturate(p.finish.y+compression*2.0));
    gloss*=smoothstep(0.0,0.15,shell);
    gloss+=art.a*warm*glaze*(shine*0.19+ribbon*0.055);
    float3 room=max(float3(0.025),art.aaa-base);
    color=base+gloss*room/(room+0.70*gloss);
    if (p.finish.x>0.5) {
        // Print beneath the clear coat. The holographic reflection follows
        // the deformed normal, including the depression under a fingertip.
        float phase=reflected.x*4.2+reflected.y*1.8+dot(uv,float2(5.8,3.1));
        float3 spectrum=0.5+0.5*cos(phase+float3(0.0,2.09,4.19));
        float3 foil=mix(float3(1.0,0.72,0.24),spectrum,0.52);
        color=mix(color,art.a*foil,0.075+0.22*rim+0.10*soft);
        // Grain is fixed in print space. Only its brightness changes as
        // the light passes over the facets. Filter out subpixel flecks.
        float2 grid=uv*35.0;
        float2 cell=floor(grid);
        float seed=fract(sin(dot(cell,float2(13.23,83.71)))*15301.37);
        float2 d=fract(grid)-0.5;
        float facet=smoothstep(0.90,1.0,cos(phase+seed*6.283));
        float fleck=exp(-dot(d,d)*27.0)*facet*smoothstep(0.48,0.94,seed);
        float visible=smoothstep(48.0,115.0,min(p.placement.z,p.placement.w));
        color+=art.a*glaze*(foil*(0.19*ribbon+0.26*shine)+mix(foil,warm,0.48)*fleck*visible*0.76);
    }
    return float4(min(color,art.aaa),art.a);
}
// A continuous foil ribbon. X runs along the sealed edge. The distance
// behind the moving tear determines the free section's curl and sheen.
struct FoilVertex {
    float4 position [[position]];
    float2 uv;
    float fold;
    float freeEdge;
    float turn;
};
vertex FoilVertex foilVertex(uint index [[vertex_id]], constant float4 *args [[buffer(0)]]) {
    // Eight connected bands, alternating direction so each joining
    // triangle is degenerate. The attached edge retains its exact UVs.
    uint band=index/386;
    float t=float((index%386)/2)/192.0;
    if ((band & 1u) != 0u) t=1.0-t;
    float row=(float(band)+float(index%2))/8.0;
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
    // Overlap the antialiased crimp only where the laminate is sealed.
    float edge=0.135*height+fringe+1.35*(1.0-smoothstep(0.0,0.04,dist));
    float2 point=float2(width*(x+side*shift),args[1].z+row*edge-width*lift);
    float curl=fold*(1.45+0.70*sin(3.6*u+progress*2.0));
    float across=1.0-row;
    float turn=curl*(0.40+1.35*across);
    // A shallow cylindrical roll across the free flap. The top crimp
    // can turn past vertical, revealing the silver backing.
    point.x+=side*fold*edge*(0.36*across+0.14*sin(across*3.14159));
    point.y+=edge*across*(1.0-cos(curl*(0.40+0.675*across)));
    point.y-=width*fold*(0.025+0.035*u);

    FoilVertex out;
    out.position=float4(point/float2(width,args[1].w)*float2(2,-2)+float2(-1,1),0.5,1);
    out.uv=float2(x,row*edge/height);
    out.fold=fold;
    out.freeEdge=u;
    out.turn=turn;
    return out;
}
fragment float4 foilFragment(FoilVertex v [[stage_in]],texture2d<float> paper [[texture(0)]]) {
    float4 col=paper.sample(bilinear,v.uv);
    float shine=sin(v.fold*8.0+v.freeEdge*5.3+v.turn*1.9);
    float underside=smoothstep(1.40,1.67,v.turn);
    float crinkle=0.065*sin(192.0*v.uv.x+v.turn*7.4);
    float3 silver=float3(0.65,0.71,0.78)*(0.77+0.18*cos(3.7*v.turn)+crinkle);
    // A moving crease catches the light just behind the tear. Its
    // intensity falls with tension as the released ribbon relaxes.
    float crease=(v.fold-0.21)*17.0;
    float ridge=exp(-crease*crease)*smoothstep(0.0,0.12,v.freeEdge);
    col.rgb=mix(col.rgb,col.a*silver,underside);
    col.rgb+=col.a*float3(0.86,0.93,1.0)*0.21*ridge;
    float k=smoothstep(0.0,0.08,v.freeEdge);
    col.rgb*=1.0-0.27*k*saturate(-shine);
    col.rgb+=col.a*float3(0.94,0.97,1.0)*k*0.43*pow(saturate(shine),4.0);
    return float4(min(col.rgb,col.aaa),col.a);
}
