import {type Visit,type Point,maskCell,fogCell,onFace,itemArt,clamp,toys} from './state';
export const base='/room/spa/';
export async function assets(){
 const kit=await (await fetch(base+'kit.json')).json();
 const pics:Record<string,HTMLImageElement>={};
 await Promise.all((kit.entries as string[]).map(async id=>{
   const img=new Image();img.src=base+id+'.webp';await img.decode();pics[id]=img;
 }));
 return {pics,tints:kit.tints as {mask:string[]}};
}
export function painter(canvas:HTMLCanvasElement,assets:Awaited<ReturnType<typeof import('./paint').assets>>){
 const {pics,tints}=assets;
 const ctx=canvas.getContext('2d')!;
 const reduce=matchMedia('(prefers-reduced-motion:reduce)').matches;
 const draw=(id:string,x:number,y:number,w:number,h:number,stretch=false)=>{
  const img=pics[id];const r=Math.min(w/img.width,h/img.height);
  const iw=stretch?w:r*img.width,ih=stretch?h:r*img.height;
  ctx.drawImage(img,x+(w-iw)/2,y+(h-ih)/2,iw,ih);
 };
 const circle=(x:number,y:number,r:number,c:string)=>{ctx.fillStyle=c;ctx.beginPath();ctx.arc(x,y,r,0,Math.PI*2);ctx.fill();};
 const waves=Array(148).fill(0),speed=Array(148).fill(0);
 const col=(x:number)=>clamp(Math.floor((x-122)/5),0,147);
 function splash(x:number,power=14){
   for(let i=0;i<148;++i)speed[i]+=power*Math.exp(-((i-col(x))**2)/26);
 }
 type Effect=Point&{vx:number;vy:number;life:number;id:string};
 const drops:Effect[]=[];
 function burst(x:number,y:number,id='water',n=15){
   for(let i=0;i<n;i++)drops.push({x,y,vx:Math.random()*226-113,vy:-140-Math.random()*260,
     life:.58+Math.random()*.5,id});
   if(drops.length>150)drops.splice(0,drops.length-150);
 }
 const fx={face:'',until:0,shower:0,stream:0,blink:0,held:null as null|{id:string,p:Point},
   picked:-1,pour:0,droplets:false};
 const color:Record<string,string>={rose:'#f5aab6',sunshine:'#f5da87',mint:'#91d9c4',ocean:'#79ceef',galaxy:'#b2afe9',yuzu:'#f4c85d'};
 function frame(s:Visit,t:number,dt:number){
   const age=reduce?0:t;
   ctx.setTransform(1.5,0,0,1.5,0,0);
   ctx.clearRect(0,0,1024,700);
   draw('sky',0,0,1024,700,true);
   draw('wall-shelf',795,146,192,77);
   const mood=t<fx.until?fx.face:s.towel?'cozy':s.eyes||s.mask.some(x=>x>=0)||age%5>4.84?'zen':'happy';
   function figure(){
    ctx.save();ctx.beginPath();ctx.rect(0,0,510,452);ctx.clip();
    ctx.translate(0,1.8*Math.sin(age*2)+(mood==='sneeze'?Math.sin(age*37)*7:0));
    draw('bust',48,75.4,468,415.74);
    draw('spa-swimsuit',216,408,132,180);
    if(s.towel)draw('tool-towel',192,407,180,112);
    for(let i=0;i<320;i++){
      const p=maskCell(i);if(s.mask[i]>=0&&onFace(p))circle(p.x,p.y,9,tints.mask[s.mask[i]]);
    }
    draw('girl-spa-'+mood,48,75.4,468,702);
    draw('fringe',48,75.4,468,415.74);
    if(s.eyes)draw('overlay-cucumbers-on-eyes',48,75.4,468,702);
    if(fx.droplets)for(let i=0;i<6;i++)circle(208+i*29,357+Math.sin(i*8)*10,3,'#b7e5fa');
    for(const [i,p] of s.foam.entries())draw('foam-cluster-'+p.t,p.x-38,p.y-25+Math.sin(i+age*2)*3,76,54);
    if(s.cap>=0)draw('tool-sheepTowel-'+s.cap,130,136,304,165);
    ctx.restore();
   }
   draw('mirror',528,108,220,224);
   ctx.save();ctx.beginPath();ctx.roundRect(562,133,152,171,66);ctx.clip();
   ctx.translate(638,220);ctx.scale(-.52,.52);ctx.translate(-282,-290);figure();ctx.restore();
   if(s.fog){
    ctx.save();ctx.beginPath();ctx.roundRect(560,128,156,178,68);ctx.clip();
    s.wiped.forEach((v,i)=>{if(!v){const p=fogCell(i);circle(p.x,p.y,7.6,i%3?'#e7f5f4':'#e0f2f2');}});
    ctx.restore();
   }
   if(s.level>39)for(let i=0;i<3;i++)draw('steam-curl',425+i*140,395+Math.sin(age*2+i)*10,35,64);
   ctx.beginPath();ctx.ellipse(494,671,375,17,0,0,2*Math.PI);ctx.fillStyle='#caa884';ctx.fill();
   ctx.save();ctx.beginPath();ctx.rect(100,399,784,126);ctx.clip();draw('tub-back',100,400,784,228,true);ctx.restore();
   ctx.fillStyle='#dcedf6';ctx.beginPath();ctx.roundRect(379,444,467,168,[8,8,39,39]);ctx.fill();
   figure();
   const dy=dt*60;
   if(s.running)splash(809,1.7);
   for(let i=0;i<148;i++)speed[i]+=((waves[i-1]??0)+(waves[i+1]??0)-2*waves[i])*.32*dy-waves[i]*.025*dy;
   for(let i=0;i<148;i++){speed[i]*=Math.pow(.94,dy);waves[i]=clamp(waves[i]+speed[i]*dy,-18,18);}
   const mean=waves.reduce((a,b)=>a+b,0)/148;
   for(let i=0;i<148;i++)waves[i]-=mean;
   const y=624-s.level;
   const surface=(x:number)=>y+waves[col(x)]+Math.cos(x/35+age*2)*1.5;
   ctx.save();ctx.beginPath();ctx.roundRect(379,421,467,191,[8,8,39,39]);ctx.clip();
   if(s.level>1){
     ctx.beginPath();ctx.moveTo(120,624);
     for(let i=0;i<=148;i++)ctx.lineTo(122+5*i,surface(122+5*i));
     ctx.lineTo(864,624);ctx.closePath();
     ctx.save();ctx.clip();
     if(s.color==='rainbow'){
       const colors=['#ecacc8','#ffd490','#fae494','#a9e1cb','#a0d5fa','#c7bae8'];
       colors.forEach((c,i)=>{ctx.fillStyle=c;ctx.fillRect(120+i*124,429,125,208);});
     }else if(s.color){ctx.fillStyle=color[s.color];ctx.fillRect(120,429,744,208);}
     else draw('water-surface',122,y-27,740,s.level+44,true);
     for(let i=0;i<12;i++)circle(396+(i*97)%406,619-(i*71+age*12)%s.level,2.8,'#ecfafd');
     ctx.restore();
     ctx.strokeStyle='#f6fdff';ctx.lineWidth=5;ctx.stroke();
     for(let i=0;i<s.soap;i++){const x=412+(i*119)%384;draw('foam-cluster',x-26,surface(x)-20,52,38);}
   }
   ctx.restore();
   if(s.waiting)draw('bomb-'+s.waiting,570,559,53,53);
   for(let i=0;i<s.toys.length;i++){
    const b=s.toys[i],k=toys.indexOf(b.kind),h=[36,44,32,24,42][k],w=[42,48,52,42,44][k];
    if(i!==fx.picked){
     const rest=Math.min(618-h,surface(b.x)+(2*[.42,.32,.5,.62,.4][k]-1)*h);
     b.dy+=(rest-b.y)*dt*32-b.dy*dt*6;b.y=clamp(b.y+dt*b.dy,265,620-h);
     b.x+=dt*b.dx;b.dx*=Math.pow(.986,dy);
     if(b.x<431||b.x>793)b.dx*=-.7;
     b.x=clamp(b.x,431,793);
     for(let j=0;j<i;j++){
       const other=s.toys[j];
       if(Math.hypot(other.x-b.x,other.y-b.y)<82){const force=(b.x>=other.x?1:-1)*dt*190;b.dx+=force;other.dx-=force;}
     }
    }
    ctx.save();ctx.translate(b.x,b.y);ctx.rotate(.075*Math.sin(age*3+i));draw('toy-'+b.kind,-w,-h,2*w,2*h);ctx.restore();
   }
   if(s.running){
     ctx.fillStyle='#a9dcf6';ctx.fillRect(801,383,14,Math.max(1,y-383));
     for(let i=0;i<4;i++)circle(808,383+(i*48+age*225)%Math.max(5,y-383),3,'#effcff');
   }
   ctx.save();ctx.beginPath();ctx.rect(95,400,800,261);ctx.roundRect(379,402,467,210,39);ctx.clip('evenodd');
   ctx.fillStyle='#fdf8ee';ctx.beginPath();ctx.roundRect(118,451,748,193,[16,16,68,68]);ctx.fill();
   draw('tub-front',100,446,784,198,true);ctx.restore();
   ctx.beginPath();ctx.moveTo(379,486);ctx.lineTo(379,573);ctx.quadraticCurveTo(379,612,418,612);ctx.lineTo(807,612);ctx.quadraticCurveTo(846,612,846,573);ctx.lineTo(846,486);ctx.strokeStyle='#8bb6c9';ctx.lineWidth=4;ctx.stroke();
   for(const x of [193,738])draw('claw-foot',x,635,54,44);
   draw('faucet',765,250,122,151);
   ctx.strokeStyle='#ba8950';ctx.lineWidth=5;ctx.beginPath();ctx.moveTo(839,391);ctx.lineTo(837,s.draining?403:447);ctx.stroke();
   circle(837,s.draining?413:455,17,'#b2855b');circle(837,s.draining?413:455,10,'#f7d683');
   if(fx.shower>t){
    draw('tool-shower',314,75,86,133);
    for(let i=0;i<34;i++)circle(187+(i*73)%176,146+(i*79+age*427)%269,4,'#7acbef');
   }
   for(const p of s.bubbles){
    circle(p.x,p.y,27,'#e3f3ff');ctx.strokeStyle='#a67fbe';ctx.lineWidth=2;ctx.stroke();draw('sparkle',p.x-18,p.y-18,36,36);
   }
   for(const d of drops){d.x+=dt*d.vx;d.y+=dt*d.vy;d.vy+=dt*612;d.life-=dt;
      if(d.id==='water')circle(d.x,d.y,4,'#74b3e0');else draw(d.id,d.x-12,d.y-12,24,24);
   }
   for(let i=drops.length-1;i>=0;i--)if(drops[i].life<0)drops.splice(i,1);
   if(fx.held)draw(itemArt(fx.held.id),fx.held.p.x-45,fx.held.p.y-74,90,84);
 }
 return {frame,burst,splash,fx};
}
