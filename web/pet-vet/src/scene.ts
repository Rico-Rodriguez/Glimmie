import { Application, Sprite, Texture } from 'pixi.js';
import { type Game, type Activity, steps } from './catalog';
import type { Draft } from './save';

// Draw the native vector layers into bounded transparent textures. Use the SVG viewBox,
// not the default 300x150 intrinsic size of an SVG with no explicit pixel dimensions.
const cache=new Map<string,Promise<HTMLImageElement>>();
function picture(src:string):Promise<HTMLImageElement>{
  let existing=cache.get(src);
  if(!existing){
    existing=new Promise((resolve,reject)=>{
      const image=new Image();
      image.onload=()=>resolve(image);
      image.onerror=()=>{cache.delete(src);reject(Error('Missing art: '+src));};
      image.src=src;
    });
    if(cache.size>=24)cache.delete(cache.keys().next().value!);
    cache.set(src,existing);
  }
  return existing;
}

const W=760,H=560;
function surface(width=W,height=H){
  const c=document.createElement('canvas');c.width=width;c.height=height;
  return c;
}
const work=surface(W*2,H*2);
const ctx=work.getContext('2d')!;
ctx.scale(2,2);
ctx.imageSmoothingQuality='high';
function seat(x:number,y:number,w:number){
  ctx.fillStyle='#ce796a'; ctx.beginPath();ctx.ellipse(x,y+13,w,29,0,0,Math.PI*2);ctx.fill();
  ctx.fillStyle='#ffdac0'; ctx.beginPath();ctx.ellipse(x,y+6,w,29,0,0,Math.PI*2);ctx.fill();
  ctx.fillStyle='#f6a88c'; ctx.beginPath();ctx.ellipse(x,y,w,29,0,0,Math.PI*2);ctx.fill();
}
function symbol(text:string,x:number,y:number,size:number) {
  ctx.textAlign='center';ctx.textBaseline='middle';ctx.font=size+'px "Segoe UI Emoji", "Apple Color Emoji", sans-serif';
  ctx.fillText(text,x,y);
}
async function pet(step:number){
  const points=await (await fetch('/room/anchors.json')).json();
  const [bunny,eye,mouth,prop]=await Promise.all(['bunny',['sad','open','happy'][step],
    ['frown','smile','grin'][step],['scrape','scrapeClean','bandage'][step]]
    .map(id=>picture('/room/'+id+'.png')));
  return ()=>{
    seat(380,508,253);
    ctx.save();ctx.translate(80,-110);
    ctx.drawImage(bunny,0,0,600,660);
    ctx.drawImage(eye,176,points.eye[1]-62,248,120);
    ctx.drawImage(mouth,points.mouth[0]-40,points.mouth[1]-19,80,50);
    ctx.drawImage(prop,points.paw[0]-70,points.paw[1]-70,140,140);
    if(step<2){
      ctx.beginPath();ctx.arc(points.paw[0],points.paw[1],54,0,Math.PI*2);
      ctx.strokeStyle='#a64051';ctx.lineWidth=7;ctx.stroke();
      ctx.strokeStyle='white';ctx.setLineDash([7,6]);ctx.lineWidth=4;ctx.stroke();
    }
    ctx.restore();
  };
}

async function layers(game:Game,a:Activity,d:Draft) {
  if(game.id==='pet-vet')return pet(d.picks.length);
  const hero=a.hero??game.hero;
  const art=hero?.src ? await picture(hero.src):null;
  const list=steps(a,d.run);
  const layers=await Promise.all(d.picks.map(async(id,i)=>{
    const step=list[i],c=step.choices.find(c=>c.id===id)!;
    return {anchor:step.anchor,icon:c.icon,image:c.art?.src?await picture(c.art.src):null};
  }));
  return ()=>{
    const ratio=art?art.naturalWidth/art.naturalHeight:1;
    const w=Math.min(600,495*ratio), h=w/ratio, x=(W-w)/2, y=510-h;
    seat(380,510,Math.min(334,w*.57));
    if(art)ctx.drawImage(art,x,y,w,h);
    else symbol(a.icon||game.icon,380,300,265);
    let slot=0;
    for(const layer of layers){
      const anchor=layer.anchor;
      const cx=anchor?x+w*anchor.x/100:slot%2 ? 675 : 85;
      const cy=anchor?y+h*anchor.y/100:420-145*Math.floor(slot/2);
      const width=anchor?w*(anchor.size??24)/100:108;
      if(!anchor){seat(cx,cy+48,70);slot++;}
      if(layer.image){
        const height=width*layer.image.naturalHeight/layer.image.naturalWidth;
        ctx.drawImage(layer.image,cx-width/2,cy-height/2,width,height);
      } else symbol(layer.icon,cx,cy,width*.86);
    }
  };
}

export async function studio(host:HTMLElement){
  const app=new Application();
  await app.init({width:W,height:H,resolution:Math.min(2,devicePixelRatio),preference:'webgl',
    antialias:true,backgroundAlpha:0,autoStart:false});
  host.append(app.canvas);
  const sheet=new Sprite(Texture.from(work));
  sheet.width=W;sheet.height=H;
  app.stage.addChild(sheet);
  app.canvas.addEventListener('webglcontextrestored',()=>{sheet.texture.source.update();app.render();});
  return async (g:Game,a:Activity,d:Draft,isCurrent:()=>boolean)=>{
    const draw=await layers(g,a,d);
    if(!isCurrent())return;
    ctx.clearRect(0,0,W,H);
    draw();
    sheet.texture.source.update();
    app.render();
  };
}

export async function postcard(gameId:string) {
  const backdrop=await picture('/room/'+gameId+'.webp');
  const canvas=surface(1520,1120), pen=canvas.getContext('2d')!;
  const scale=Math.max(canvas.width/backdrop.width,canvas.height/backdrop.height);
  const w=backdrop.width*scale,h=backdrop.height*scale;
  pen.drawImage(backdrop,(canvas.width-w)/2,(canvas.height-h)/2,w,h);
  pen.drawImage(work,0,0);
  return new Promise<Blob>((resolve,reject)=>canvas.toBlob(b=>b?resolve(b):reject(Error('No image')),'image/png'));
}
