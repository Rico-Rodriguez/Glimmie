import type { RealApi } from './api';
import './atelier.css';
export type Brush = CanvasRenderingContext2D;
export type Pt = [number, number];
export const within=(x:number,y:number,a:number,b:number,r:number)=>Math.hypot(x-a,y-b)<=r;
export const limit=(n:number,a:number,b:number)=>Math.min(b,Math.max(a,n));
export const uid=()=>crypto.randomUUID();
export const validPt=(p:any)=>Array.isArray(p)&&p.length===2&&p.every(Number.isFinite);
export function local(c:Brush,x:number,y:number,s:number,draw:()=>void,rot=0){
 c.save();c.translate(x,y);c.rotate(rot);c.scale(s,s);draw();c.restore();
}
export function oval(c:Brush,x:number,y:number,w:number,h:number,fill:string,edge=''){
 c.beginPath();c.ellipse(x,y,w,h,0,0,Math.PI*2);c.fillStyle=fill;c.fill();
 if(edge){c.strokeStyle=edge;c.lineWidth=4;c.stroke()}
}
export function symbol(c:Brush,icon:string,x:number,y:number,size=52){
 c.font=size+'px system-ui';c.textAlign='center';c.textBaseline='middle';c.fillStyle='#713c44';c.fillText(icon,x,y);
}
export function stroke(c:Brush,ps:Pt[],color:string,w:number){
 if(!ps.length)return;
 c.beginPath();c.moveTo(...ps[0]);for(const p of ps)c.lineTo(...p);c.lineTo(ps.at(-1)![0]+.05,ps.at(-1)![1]);c.strokeStyle=color;c.lineWidth=w;c.lineJoin=c.lineCap='round';c.stroke();
}
const paths=new WeakMap<object,Path2D>();
export function paint(c:Brush,parts:any[],tone='',skip=''){
 for(const p of parts){
   if(!p.d||skip&&p.role===skip)continue;
   let path=paths.get(p);if(!path){path=new Path2D(p.d);paths.set(p,path)}
   if(p.fill&&p.fill!=='none'){c.fillStyle=tone&&['main','skin','hair','eye'].includes(p.tintRole)?tone:p.fill;c.fill(path,'evenodd')}
   if(p.stroke&&p.strokeWidth){c.strokeStyle=p.stroke;c.lineWidth=p.strokeWidth;c.lineCap=c.lineJoin='round';c.stroke(path)}
 }
}
export function sprite(c:Brush,o:any,x:number,y:number,w:number,h=w,tone=''){
 if(!o?.parts)return;
 const [a,b,r,t]=o.artRect||o.bbox;
 if(!r||!t)return;
 local(c,x,y,Math.min(w/r,h/t),()=>{c.translate(-a-r/2,-b-t/2);paint(c,o.parts,tone)});
}
export type Button=[string,string|((c:Brush)=>void),()=>void,boolean?];
type Touch=(kind:'start'|'move'|'end'|'cancel',x:number,y:number)=>void;
export async function atelier(root:HTMLElement,api:RealApi,id:string,assets:string[]){
 const host=document.createElement('section');host.className='at-room';
 host.innerHTML='<canvas class="at-stage" width="1200" height="900"></canvas><div class="at-nav"></div><div class="at-tools"></div><div class="at-items"></div><div class="at-badge" aria-live="polite"></div>';
 root.replaceChildren(host);
 const canvas=host.querySelector('canvas')!,c=canvas.getContext('2d')!,data:Record<string,any>={},base='/room/'+id+'/';
 await Promise.all(assets.map(async key=>{
   if(key.startsWith('@')){
     const img=new Image();img.src=base+key.slice(1)+'.webp';await img.decode();data[key]=img;
   }else{
     const res=await fetch(base+key+'.json');if(!res.ok)throw Error('Missing '+key);data[key]=await res.json();
   }
 }));
 const badge=host.querySelector<HTMLElement>('.at-badge')!;
 const money=()=>badge.textContent='★ '+api.coins();
 // The clipped strips must still advertise more choices to pre-readers.
 function row(name:string,items:Button[]){
   const box=host.querySelector<HTMLElement>('.at-'+name)!;
   const focus=box.contains(document.activeElement)?document.activeElement?.getAttribute('aria-label'):null;
   let old=box.scrollLeft,top=box.scrollTop;
   box.replaceChildren();box.classList.toggle('at-more',items.length>4);
   for(const [label,icon,action,active] of items){
     const el=document.createElement('button');el.setAttribute('aria-label',label);el.title=label;
     if(active!==undefined)el.setAttribute('aria-pressed',String(active));
     if(typeof icon==='string')el.textContent=icon;
     else{const mini=document.createElement('canvas');mini.width=mini.height=120;icon(mini.getContext('2d')!);el.append(mini)}
     el.onclick=action;box.append(el);if(label===focus)el.focus({preventScroll:true});
   }
   box.scrollLeft=old;box.scrollTop=top;
   host.querySelector('.at-next-'+name)?.remove();
   if(items.length>4){
     const arrow=document.createElement('button');
     arrow.className='at-next at-next-'+name;arrow.setAttribute('aria-label','More '+name);
     arrow.onclick=()=>{
       const vertical=getComputedStyle(box).flexDirection==='column';
       const point=vertical?'scrollTop':'scrollLeft';
       const span=vertical?box.clientHeight:box.clientWidth;
       const max=(vertical?box.scrollHeight:box.scrollWidth)-span;
       box[point]=box[point]>=max-2?0:Math.min(max,box[point]+span-10);
       api.sound('flip');
     };
     host.append(arrow)
   }
 }
 function menu(nav:Button[],tools:Button[],items:Button[]){
   row('nav',[['Home','🏠',api.home],['Sound',api.muted()?'🔇':'🔊',()=>{api.toggleMute();menu(nav,tools,items)}],...nav]);
   row('tools',tools);row('items',items);money();
 }
 const particles:{x:number;y:number;t:number;icon:string}[]=[];
 let raf=0,active=-1,scale=1,ox=0,oy=0;
 function burst(x=512,y=390,icon='✨'){particles.push({x,y,t:performance.now(),icon})}
 function plate(img:HTMLImageElement){
   // Anchor the wall/floor seam to the scene, even when the controls move
   // below the character. Extend the floor to the bottom of a tall screen.
   const top=-oy/scale,height=canvas.height/scale;
   const seam=id==='dress-up'?.85:.77;
   const wall=(id==='dress-up'?666:627)-top;
   const w=Math.max(canvas.width/scale,img.width*wall/(img.height*seam));
   const x=512-w/2;
   c.drawImage(img,0,0,img.width,img.height*seam,x,top,w,wall);
   c.drawImage(img,0,img.height*seam,img.width,img.height*(1-seam),x,top+wall-1,w,height-wall+1);
 }
 function play(draw:(t:number,dt:number)=>void,touch:Touch,reset:()=>void){
   let last=0;
   function frame(now:number){
     const w=canvas.clientWidth,h=canvas.clientHeight,dpr=Math.min(2,devicePixelRatio);
     if(w&&h){
       if(canvas.width!==Math.round(w*dpr)||canvas.height!==Math.round(h*dpr)){
         canvas.width=Math.round(w*dpr);canvas.height=Math.round(h*dpr)
       }
       const portrait=h>w,short=!portrait&&h<=510;
       const span=portrait?(id==='salon'?735:id==='fairies'?865:800):1024;
       scale=Math.min(canvas.width/span,canvas.height/834*(portrait?.8:1));
       ox=canvas.width/2-512*scale;
       oy=canvas.height*(portrait?.465:short?.45:.5)-417*scale;
       c.setTransform(scale,0,0,scale,ox,oy);c.clearRect(-ox/scale,-oy/scale,canvas.width/scale,canvas.height/scale);
       draw(now*.001,Math.min(.05,(now-last)*.001));last=now;
       for(const p of particles){
         const f=(now-p.t)/820;
         if(f<1)for(let i=0;i<10;i++)symbol(c,p.icon,p.x+Math.cos(i*.628)*200*f,p.y+Math.sin(i*.628)*165*f-90*f,44*(1-f)+5)
       }
       while(particles.length&&now-particles[0].t>820)particles.shift();
       if(!canvas.dataset.artReady)canvas.dataset.artReady='true';
     }
     raf=requestAnimationFrame(frame);
   }
   function send(e:PointerEvent,k:Parameters<Touch>[0]){
     const r=canvas.getBoundingClientRect();
     touch(k,((e.clientX-r.left)*canvas.width/r.width-ox)/scale,((e.clientY-r.top)*canvas.height/r.height-oy)/scale)
   }
   canvas.onpointerdown=e=>{if(active>=0)return;active=e.pointerId;canvas.setPointerCapture(active);send(e,'start')};
   canvas.onpointermove=e=>{if(active===e.pointerId)send(e,'move')};
   canvas.onpointerup=e=>{if(active===e.pointerId){active=-1;send(e,'end')}};
   canvas.onpointercancel=e=>{if(active===e.pointerId){active=-1;send(e,'cancel')}};
   const off=api.onChange(()=>{active=-1;reset();money()});
   raf=requestAnimationFrame(frame);
   return ()=>{off();cancelAnimationFrame(raf);host.remove()}
 }
 let revision=0;
 function save(value:any,amount=0,receipt:string=uid()){
   const seq=++revision;canvas.dataset.saved="pending";
   return api.save(structuredClone(value),amount?{id:receipt,amount}:undefined).then(ok=>{if(seq===revision)canvas.dataset.saved=String(ok);money();return ok})
 }
 function photo(){
   const a=10+Math.floor(Math.random()*20),b=4+Math.floor(Math.random()*10);
   if(prompt('Grown-ups: to download this picture, what is '+a+' + '+b+'?')?.trim()!==String(a+b)){badge.textContent='Not downloaded';return;}
   const link=document.createElement('a');link.href=canvas.toDataURL('image/png');link.download='Glimmie-'+id+'.png';link.click();badge.textContent='PNG download started'
 }
 return {host,canvas,c,data,menu,plate,play,save,photo,burst};
}
