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
                         constant float2 &jitter [[buffer(1)]],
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
    out.position.xy+=jitter;
    return out;
}
constexpr sampler latitude(coord::normalized, s_address::repeat, t_address::clamp_to_edge,
                           filter::linear, mip_filter::linear);
float3 roomLight(texture2d<float> room, float3 ray, float lod) {
    float2 uv=float2(atan2(ray.x,ray.z)*0.159154943,asin(clamp(ray.y,-1.0,1.0))*0.318309886)+0.5;
    return room.sample(latitude,uv,level(lod)).rgb;
}
float3 linearInk(float4 ink) {
    float3 rgb=saturate(ink.rgb/max(ink.a,0.001));
    return select(rgb/12.92,powr((rgb+0.055)/1.055,float3(2.4)),rgb>0.04045);
}
float3 displayColor(float3 radiance) {
    // Luminance-based film shoulder keeps saturated highlights in gamut
    // without turning red cheeks orange or losing the dark pen strokes.
    float3 x=max(radiance,float3(0.0));
    float peak=max(max(x.r,x.g),max(x.b,0.0001));
    float film=peak<0.72 ? peak : 1.0-0.28*exp((0.72-peak)/0.28);
    x*=film/peak;
    return select(x*12.92,1.055*powr(x,float3(1.0/2.4))-0.055,x>0.0031308);
}
// Split-sum GGX IBL. The two terms approximate the view-dependent
// integrated Smith visibility and Schlick Fresnel of the filtered lobe.
float3 materialLight(texture2d<float> room,float3 base,float3 n,float3 eye,
                     float rough,float metallic,float occlusion,float haze) {
    float nv=saturate(dot(n,eye));
    float4 abcd=rough*float4(-1,-.0275,-.572,.022)+float4(1,.0425,1.04,-.04);
    float a=min(abcd.x*abcd.x,exp2(-9.28*nv))*abcd.x+abcd.y;
    float2 brdf=float2(-1.04,1.04)*a+abcd.zw;
    float3 f0=mix(float3(.038),base,metallic);
    float3 spec=roomLight(room,reflect(-eye,n),rough*5.0)*(f0*brdf.x+brdf.y);
    float3 irradiance=roomLight(room,n,6.0);
    float3 diffuse=base*(1.0-metallic)*(1.0-f0)*irradiance;
    float3 light=1.31*occlusion*(diffuse+spec);
    return mix(light,float3(.49,.54,.63),haze);
}
fragment float4 vinylFragment(Pixel in [[stage_in]],constant Params &p [[buffer(0)]],
                              texture2d<float> elevation [[texture(0)]],
                              texture2d<float> ink [[texture(1)]],
                              texture2d<float> room [[texture(2)]]) {
    float2 uv=in.uv;
    float4 art=ink.sample(bilinear,uv);
    if(art.a<0.025) discard_fragment();
    float4 map=elevation.sample(bilinear,uv);
    float2 xy=map.gb*2.0-1.0;
    float2 slope=xy*rsqrt(max(0.018,1.0-dot(xy,xy)));
    float contact=0.0;
    if (p.finger.z>0.001) {
        float2 r=uv-p.finger.xy;
        float scale=clamp(p.placement.z/96.0,0.72,1.8);
        float d=dot(r,r)*scale*scale;
        float2 terms=exp(-d*float2(22.0,9.0))*float2(1.22,-.22)*p.finger.z;
        contact=terms.x+terms.y;
        slope=slope*(1.0-contact)-2.0*r*scale*scale*map.r*(p.finger.w/p.placement.z)*dot(terms,float2(22,9));
    }
    slope+=0.35*(uv-.5)*map.r;
    float3 n=normalize(float3(p.basis.xy*slope.x+p.basis.zw*slope.y,1));
    float3 eye=normalize(float3(p.camera.zw,1));
    float3 pigment=linearInk(art);
    pigment*=mix(.70,1.0,smoothstep(.025,.32,dot(pigment,float3(.2126,.7152,.0722))));
    float foil=p.finish.x;
    float3 ray=reflect(-eye,n);
    if (foil>.5) {
        float phase=ray.x*4.2+ray.y*1.8+dot(uv,float2(5.8,3.1));
        float3 tint=.5+.5*cos(phase+float3(0,2.09,4.19));
        pigment=mix(pigment,tint,.09*smoothstep(.12,.38,map.r));
    }
    float rough=clamp(map.a+.034+.09*contact-.07*foil,.105,.52);
    float ao=1.0-.20*(1.0-smoothstep(0.0,.38,map.r))-.13*contact;
    // The ink line at the weld sees less of the room than the inflated
    // crown. A narrow contact zone keeps black line work legible.
    ao*=mix(.32,1.0,smoothstep(.0,.52,map.r));
    float3 light=materialLight(room,pigment,n,eye,rough,foil*.17,ao,.002*(1.0-p.finish.y));
    // Domed puffy read (1.25 spec R6). The compressed edge band of
    // the height field darkens 22 percent, the way a real puffy
    // sticker's rim catches less light than its crown. One key
    // hotspot rides the dome: a tight Blinn-Phong term from a
    // single key direction, gated by height so it can only sit on
    // the crown, small enough to stay a countable few percent of
    // the print. No stipple, no printed texture: the dome is the
    // texture.
    float edgeBand=1.0-0.22*(1.0-smoothstep(0.10,0.34,map.r));
    float3 keyDir=normalize(float3(-0.48,0.81,0.65));
    float3 halfVec=normalize(eye+keyDir);
    float hotspot=pow(saturate(dot(n,halfVec)),90.0)*smoothstep(0.45,0.80,map.r);
    light=light*edgeBand+float3(1.0,0.98,0.94)*hotspot*0.55;
    return float4(light*art.a,art.a);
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
vertex FoilVertex foilVertex(uint index [[vertex_id]], constant float4 *args [[buffer(0)]], constant float2 &jitter [[buffer(1)]]) {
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
    out.position.xy+=jitter;
    return out;
}
fragment float4 foilFragment(FoilVertex v [[stage_in]],texture2d<float> paper [[texture(0)]],
                             texture2d<float> room [[texture(2)]]) {
    float4 col=paper.sample(bilinear,v.uv);
    float underside=smoothstep(1.40,1.67,v.turn);
    float crimp=sin(440.0*v.uv.x+v.turn*5.0);
    float3 base=mix(linearInk(col),float3(.74,.81,.92),underside);
    float3 n=normalize(float3(.14*crimp+v.fold*.47,-sin(v.turn),max(.12,abs(cos(v.turn)))));
    float3 light=materialLight(room,base,n,float3(0,0,1),.24+.045*crimp,
                               mix(.08,.88,underside),1.0-.13*v.fold,.001);
    return float4(col.a*light,col.a);
}

// Prelight fixed prints once. Their own luminance and fibre/crimp height
// provide tangent normals and roughness without a live full-screen pass.
kernel void stockLighting(texture2d<float> source [[texture(0)]],
                          texture2d<float,access::write> output [[texture(1)]],
                          texture2d<float> room [[texture(2)]],
                          constant uint &kind [[buffer(0)]],uint2 pos [[thread_position_in_grid]]) {
    if(pos.x>=output.get_width() || pos.y>=output.get_height()) return;
    float2 px=1.0/float2(output.get_width(),output.get_height());
    float2 uv=(float2(pos)+.5)*px;
    float4 color=source.sample(bilinear,uv,level(0));
    float2 delta=float2(px.x,0);
    float2 slope=float2(source.sample(bilinear,uv-delta,level(0)).g-source.sample(bilinear,uv+delta,level(0)).g,
                        source.sample(bilinear,uv-delta.yx,level(0)).g-source.sample(bilinear,uv+delta.yx,level(0)).g);
    bool foil=kind==2;
    bool wood=kind==0;
    float rough=(wood ? .56:(foil ? .29:.82))+.11*length(slope);
    slope*=wood ? 1.2:.50;
    if(foil) slope+=float2(.12*sin(uv.x*28.0)+.08*sin(uv.x*173.0),.06*cos(uv.y*15.0));
    float3 n=normalize(float3(slope,1));
    float3 eye=normalize(float3((uv-.5)*(kind==1 ? 0.0:.58),1));
    float3 light=materialLight(room,linearInk(color),n,eye,min(.99,rough),foil ? .07:0.0,
                               kind==1 ? .91:1.0,wood ? .026:(foil ? .001:.006));
    output.write(float4(displayColor(light)*color.a,color.a),pos);
}

vertex Pixel screenVertex(uint idx [[vertex_id]]) {
    Pixel p;
    p.uv=float2((idx<<1)&2u,idx&2u);
    p.position=float4(p.uv*float2(2,-2)+float2(-1,1),0,1);
    return p;
}
struct Resolved {
    float4 shown [[color(0)]];
    float4 history [[color(1)]];
};
fragment Resolved studioResolve(Pixel in [[stage_in]],texture2d<float> scene [[texture(0)]],
                                texture2d<float> previous [[texture(1)]],constant float4 &args [[buffer(0)]]) {
    float2 uv=in.uv;
    float2 px=1.0/float2(scene.get_width(),scene.get_height());
    float4 c=scene.sample(bilinear,uv);
    Resolved out;
    if(c.a<.001) {
        out.history=out.shown=float4(0);
        return out;
    }
    float4 lo=c,hi=c;
    if(args.w>.5) {
        float3 glow=0;
        for (int i=0;i<4;i++) {
            float2 shift=float2(i<2 ? 1.0:0.0,i<2 ? 0.0:1.0)*((i&1) ? -1.0:1.0);
            float4 tap=scene.sample(bilinear,uv+shift*px*1.45);
            lo=min(lo,tap);hi=max(hi,tap);
            glow+=max(tap.rgb-1.0,float3(0));
        }
        c.rgb+=glow*.024*c.a;
    }
    float4 current=float4(displayColor(c.rgb/c.a)*c.a,c.a);
    if(args.z>0.0) {
        float4 old=previous.sample(bilinear,uv);
        float3 a=displayColor(lo.rgb/max(.001,hi.a))*lo.a;
        float3 b=displayColor(hi.rgb/max(.001,lo.a))*hi.a;
        float weight=args.z*(1.0-smoothstep(.04,.37,abs(old.a-c.a)));
        current=mix(current,clamp(old,float4(a,lo.a),float4(b,hi.a)),weight);
    }
    out.history=current;
    // Blur never feeds the next frame. Limit it to the moving surface
    // and retain the original coverage over the stationary paper.
    if(dot(args.xy,args.xy)>.01) {
        float2 shift=args.xy*px;
        float4 taps=scene.sample(bilinear,uv-shift)+scene.sample(bilinear,uv+shift);
        current.rgb=mix(current.rgb,displayColor(taps.rgb/max(.001,taps.a))*current.a,.25*saturate(taps.a));
    }
    out.shown=current;
    return out;
}
