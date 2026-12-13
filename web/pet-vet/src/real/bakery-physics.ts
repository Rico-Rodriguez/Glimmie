import type { Bakery, Point, Treat } from './bakery-model';

// Kitchen.applyStir + MixBowl.BowlSim use surface units, not screen pixels.
// The 400 × 326 bowl is fitted to the same square as the 600-point stage.
export type Blob = Point & {r:number; mix:number; vx:number; vy:number; raw:string};
export interface Pool { blobs:Blob[]; travel:number; spoon?:Point }
const unit=(n:number,lo:number,hi:number)=>Number.isFinite(n)&&n>=lo&&n<=hi;
export const validPool=(p:Pool)=>!!p&&unit(p.travel,0,20)&&Array.isArray(p.blobs)&&p.blobs.length>0&&p.blobs.length<=260&&
  (!p.spoon||unit(p.spoon.x,-1,1)&&unit(p.spoon.y,-1,1))&&p.blobs.every(b=>!!b&&unit(b.x,-2,2)&&unit(b.y,-2,2)&&
    unit(b.r,0,.5)&&unit(b.mix,0,1)&&unit(b.vx,-10,10)&&unit(b.vy,-10,10)&&typeof b.raw==='string'&&/^[0-9A-F]{6}$/.test(b.raw));
export function stir(s:Bakery,stroke:Point[],resume=false){
  const pool:Pool=s.pool??={travel:0,blobs:Array.from({length:21},(_,i)=>({
    x:.72*Math.sqrt(i/21)*Math.cos(i*2.4),y:.72*Math.sqrt(i/21)*Math.sin(i*2.4),
    r:[.19,.12,.15,.17,.14][i%5],mix:s.mixed,vx:0,vy:0,raw:['FFF4DC','FFFCF8','FFB63D','FFF6E8','FFE288'][i%5]
  }))};
  if(!resume)delete pool.spoon;
  for(const p of stroke){
    const x=(p.x-300)/228,y=(p.y-267)/112.5,f=.9/Math.max(.9,Math.hypot(x,y));
    const q={x:x*f,y:y*f},last=pool.spoon;pool.spoon=q;
    if(!last||s.mixed===1)continue;
    const dx=q.x-last.x,dy=q.y-last.y,d=Math.hypot(dx,dy);
    if(d<=.001)continue;
    pool.travel+=d;
    let total=0,sum=0;
    for(const b of pool.blobs.slice()){
      const weight=b.r*b.r,dist=Math.hypot(b.x-q.x,(b.y-q.y)*.8);
      const pull=Math.pow(Math.max(0,1-dist/(.3+b.r*.6)),1.5),cube=b.raw==='FFE288'&&b.mix<.3;
      b.mix=Math.min(1,b.mix+d*(.075+pull*(cube?.55:.9)));
      total+=weight;sum+=b.mix*weight;
      if(!pull)continue;
      b.x+=dx*pull*(cube?.5:.85);b.y+=dy*pull*(cube?.5:.85);
      b.vx=b.vx*.84+dx*pull*3;b.vy=b.vy*.84+dy*pull*3;
      const len=Math.hypot(b.vx,b.vy);
      if(!cube&&len>.45&&b.r>.032&&pool.blobs.length<260){
        const u=b.vx/len,v=b.vy/len;
        b.r*=.74;b.vx*=.45;b.vy*=.45;
        pool.blobs.push({...b,x:b.x+(u*.9-v*.3)*b.r,y:b.y+(v*.9+u*.3)*b.r});
        b.x-=u*b.r*.9;b.y-=v*b.r*.9;
      }
    }
    for(const b of pool.blobs){
      const k=Math.max(1,Math.hypot(b.x,b.y));b.x/=k;b.y/=k;
    }
    s.mixed=Math.min(1,Math.max(s.mixed,sum/total));
    if(s.mixed>=.96||pool.travel>16)s.mixed=1;
  }
}

// First path and artRect of the three Storybook cake_frost sprites, transformed
// to native treat coordinates. These paths drive both the brush and the score.
const outlines:[string,number[]][]=[["M80.9,14.6C81.3,14.6,81.3,14.6,83.2,14.6C104.9,14.7,131.1,16.4,148.8,30.4C150.5,32.6,150.8,34.3,151.0,37.0C150.3,38.7,149.7,40.3,149.0,42.0C148.8,44.3,148.6,46.5,148.5,48.8C148.0,51.0,148.0,51.0,146.0,52.8C143.7,55.4,143.3,56.6,142.9,60.0C142.7,61.1,142.6,62.1,142.4,63.2C141.4,72.0,140.6,80.8,139.8,89.6C139.6,92.2,139.3,94.8,139.1,97.4C139.0,98.2,139.0,99.0,138.9,99.8C138.4,104.9,137.4,108.8,133.4,112.4C110.6,126.7,75.7,125.3,50.3,119.6C42.0,117.6,33.2,115.3,28.0,108.0C26.8,104.1,26.4,100.1,26.0,96.0C25.9,95.2,25.8,94.5,25.7,93.7C25.4,91.1,25.2,88.5,24.9,85.9C24.8,85.1,24.7,84.2,24.6,83.4C24.0,77.6,23.9,71.8,24.0,66.0C23.2,66.2,22.5,66.5,21.7,66.7C19.0,67.0,19.0,67.0,17.4,65.9C13.2,60.3,13.3,49.8,14.0,43.0C15.8,31.5,15.8,31.5,19.7,28.0C26.3,24.0,32.6,21.3,40.1,19.4C40.9,19.2,41.6,19.0,42.4,18.8C55.1,15.5,67.8,14.6,80.9,14.6Z",[10.8,12.6,142.2,116.1]],["M222.4,26.4C223.2,26.7,223.9,27.0,224.7,27.2C232.0,30.0,238.8,34.3,243.0,41.0C243.7,43.6,243.7,43.6,244.1,46.6C244.2,47.8,244.3,49.0,244.5,50.2C244.5,50.6,244.5,50.6,244.7,52.4C245.1,55.6,245.4,58.7,245.8,61.9C246.1,64.4,246.3,66.9,246.6,69.4C246.7,70.0,246.7,70.0,247.0,73.1C248.8,90.0,248.8,90.0,245.0,97.0C242.9,98.2,242.9,98.2,241.0,99.0C241.0,99.3,241.0,99.3,241.0,100.7C241.2,106.5,241.3,112.4,241.3,118.2C241.4,120.4,241.4,122.6,241.5,124.7C241.5,127.9,241.6,131.0,241.6,134.2C241.6,135.1,241.6,136.1,241.7,137.1C241.7,144.1,239.9,148.0,235.0,153.0C222.1,164.0,204.1,167.7,188.0,171.0C187.2,171.2,186.5,171.3,185.7,171.5C165.4,175.5,143.7,177.0,123.0,176.0C122.0,176.0,121.0,175.9,120.0,175.9C52.2,172.4,52.2,172.4,29.0,152.0C22.9,144.3,23.9,135.9,23.9,126.6C23.9,125.4,23.9,124.3,24.0,123.2C24.0,120.5,24.0,117.7,24.0,115.0C22.9,114.6,21.8,114.2,20.6,113.8C18.2,112.7,17.2,112.2,15.6,110.1C13.5,102.7,15.0,95.3,16.9,87.9C19.1,78.9,19.8,69.9,20.3,60.7C21.4,42.2,21.4,42.2,25.1,37.2C26.0,36.5,27.0,35.7,28.0,35.0C28.6,34.5,29.2,34.0,29.9,33.6C75.6,0.2,171.5,8.4,222.4,26.4Z",[11.2,-1.8,239.6,180.8]],["M254.0,37.0C259.5,42.2,260.0,46.9,260.7,54.3C260.8,55.3,260.9,56.4,261.0,57.5C261.3,59.6,261.5,61.8,261.7,64.0C262.0,66.7,262.3,69.4,262.6,72.1C265.8,97.0,265.8,97.0,262.2,102.9C260.0,105.0,260.0,105.0,257.0,105.0C257.0,105.6,257.0,106.2,257.0,106.8C257.1,113.1,257.2,119.3,257.2,125.6C257.2,127.9,257.3,130.3,257.3,132.6C257.4,136.0,257.4,139.3,257.4,142.7C257.4,143.7,257.4,144.8,257.5,145.8C257.5,153.2,256.2,156.4,251.4,161.9C221.1,189.3,164.4,189.3,126.3,187.8C95.4,186.2,54.1,183.3,29.6,161.9C25.5,157.0,24.6,152.7,24.7,146.4C24.7,145.7,24.7,145.0,24.7,144.3C24.7,142.1,24.8,139.8,24.8,137.6C24.8,136.1,24.8,134.6,24.9,133.1C24.9,129.4,24.9,125.7,25.0,122.0C24.0,121.9,23.1,121.7,22.1,121.6C18.8,121.0,17.9,120.7,16.0,118.0C12.5,110.6,14.4,103.0,16.4,95.3C19.1,85.2,19.9,75.3,20.6,64.9C20.7,62.4,20.9,60.0,21.0,57.5C21.1,56.0,21.2,54.5,21.3,53.0C21.7,46.7,23.3,40.8,28.2,36.5C71.9,1.2,211.1,0.1,254.0,37.0Z",[10.5,-1.9,257.3,197.6]]];
const boxes=[[123.9,353.8,352.2,215.4],[166.1,264.7,267.8,175.6],[200.7,190.1,198.6,140.8]];
export const glaze='M204 318C274 292 352 306 396 356C412 366 420 378 414 390Q396 426 374 392Q354 438 332 386Q310 426 286 382Q264 432 242 380Q214 404 202 356Q192 334 204 318Z';
export function silhouettes(t:Treat){
  if(t.kind==='bungeoppang')return [{path:glaze,box:[198,302,216,124],matrix:[1,0,0,1,0,0]}];
  return outlines.slice(0,t.shape).map(([path,[u,v,w,h]],i)=>{
    const box=boxes[i],[x,y,W,H]=box;
    return {path,box,matrix:[W/w,0,0,H/h,x-u*W/w,y-v*H/h]};
  });
}
const grids=new Map<string,Point[]>();
export function coverage(t:Treat){
  if(t.spread)return 1;
  const key=t.kind+t.shape;
  if(!grids.has(key)){
    const samples:Point[]=[],ctx=document.createElement('canvas').getContext('2d')!;
    const fish=t.kind==='bungeoppang',step=fish?18:22,start=fish?6:8;
    for(const {path,box:[x,y,w,h],matrix} of silhouettes(t)){
      const outline=new Path2D();outline.addPath(new Path2D(path),new DOMMatrix(matrix));
      for(let b=y+start;b<y+h;b+=step)for(let a=x+start;a<x+w;a+=step)
        if(ctx.isPointInPath(outline,a,b))samples.push({x:a,y:b});
    }
    grids.set(key,samples);
  }
  const samples=grids.get(key)!,pts=t.strokes.flat();
  return samples.filter(p=>pts.some(q=>Math.hypot(p.x-q.x,p.y-q.y)<68)).length/Math.max(1,samples.length);
}
export function brush(t:Treat,stroke:Point[]){
  const available=1200-t.strokes.reduce((z,row)=>z+row.length,0);
  const path:Point[]=[];
  for(const p of stroke){
    const last=path.at(-1);
    if(!last||Math.hypot(last.x-p.x,last.y-p.y)>9)path.push(p);
    if(path.length>=available)break;
  }
  if(available>1&&path.length>1)t.strokes.push(path);
  if(coverage(t)>.72)t.spread=true;
}
