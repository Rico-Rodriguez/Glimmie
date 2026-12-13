import type {RealApi} from '../api';
import {atelier,local,oval,paint,sprite,stroke,symbol,limit,within,uid,type Button,type Pt,type Brush} from '../atelier';
const tasks=[['comb','clips'],['shower','comb'],['clips'],['shower','comb','clips']];
const finds=['firstCut','rainbowStylist','bubbleWash','updoArtist','sparkleCrown','salonStar'];
const shades=['#804a3a','#472e3f','#ce7446','#bc834e','#9f5c83','#735491'];
const actions=['comb','clips','scissors','grow','shampoo','shower','towel','dryer','curler','straightener','dye','glitter'];
const count=29;
type Lock={length:number;curl:number;color:string;wet:number;foam:number;glitter:boolean;shift:number;leaf:boolean;clip:string};
type Client={id:string;paid:boolean;step:number;routine:number;hair:Lock[];wear:Record<string,string>;back:boolean;tie:number;changed:boolean};
type State={client:Client;wall:Client[];finds:string[];serial:number};
function client(n:number,wear?:Record<string,string>):Client{
 return {id:uid(),paid:false,step:0,routine:n%4,wear:wear??{face:['face_round','face_chubby','face_heart'][n%3],eyes:['e_dreamy','e_sparkle','e_star'][n%3],mouth:'m_grin',nose:'n_button',cheeks:'b_rosy',brows:'br_soft'},
 back:false,tie:0,changed:false,hair:Array.from({length:count},(_,i)=>({
 length:206+42*Math.sin(i*2+n),curl:i%4===0?16:7,color:shades[n%shades.length],wet:0,foam:0,glitter:false,shift:0,leaf:i===4||i===25,clip:''
 }))}
}
function fresh():State{return {client:client(0),wall:[],finds:[],serial:0}}
function good(v:Client){
 return v&&typeof v.id==='string'&&[v.paid,v.changed,v.back].every(x=>typeof x==='boolean')&&Number.isInteger(v.step)&&v.step>=0&&v.step<=3&&Number.isInteger(v.routine)&&tasks[v.routine]&&
 v.wear&&Object.values(v.wear).every(x=>typeof x==='string')&&Number.isInteger(v.tie)&&v.tie>=0&&v.tie<=3&&Array.isArray(v.hair)&&v.hair.length===count&&v.hair.every(p=>p&&
 [p.length,p.wet,p.curl,p.foam,p.shift].every(Number.isFinite)&&p.length>=35&&p.length<=340&&p.wet>=0&&p.wet<=1&&p.foam>=0&&p.foam<=8&&/^#[a-f0-9]{6}$/i.test(p.color)&&typeof p.clip==='string'&&typeof p.glitter==='boolean'&&typeof p.leaf==='boolean')
}
export function valid(data:unknown):boolean {
 const d=data as State;
 return !!(good(d?.client)&&Array.isArray(d.wall)&&d.wall.every(good)&&Array.isArray(d.finds)&&d.finds.every(k=>finds.includes(k))&&Number.isInteger(d.serial)&&d.serial>=0)
}
export async function mount(root:HTMLElement,api:RealApi){
 const {c,play,save,plate,burst,menu,host,photo,data}=await atelier(root,api,'salon',['salon','dressup','@storybook-salon-berry']);
 const kit=data.salon,d=data.dressup.items,o=kit.items;
 let s:State=api.read()??fresh(),tool='comb',dye=kit.dyes[0],clip='clip-bow',showWall=false;
 let undo:Client[]=[],gesture:Client|null=null,used=new Set<number>(),held:Pt|null=null,last:Pt=[0,0],fan=0,hop=0;
 let falling:{x:number;y:number;v:number;tint:string}[]=[];
 const art=(id:string)=>(g:Brush)=>sprite(g,o[id],60,60,105);
 const clock=()=>performance.now()/1000;
 const brush=(k:string)=>k==='dryer'&&api.owns('salon/starDryer')?'tool-star-dryer':'tool-'+k;
 function find(key:string){if(!s.finds.includes(key)){s.finds.push(key);burst(512,278)}}
 function record(k:string){
   const a=s.client;if(tasks[a.routine][a.step]===k){
     a.step++;burst(764,222,'💗');api.sound('chime');
     if(a.step===tasks[a.routine].length)hop=clock()+1.6
   }
 }
 function archive(force=false){
   const v=s.client;
   if(!force&&!v.changed)return '';
   const earns=v.changed&&!v.paid&&!s.wall.some(p=>p.id===v.id&&p.paid);
   if(earns){v.paid=true;find('salonStar')}
   v.changed=false;
   const pic=structuredClone(v);
   if(!s.wall.some(a=>JSON.stringify(a)===JSON.stringify(pic)))s.wall.push(pic);
   return earns?v.id:''
 }
 function settle(id=''){
   if(id)void save(s,4,id);else void save(s);
   controls()
 }
 function change(to:'new'|'me'|Client){
   const receipt=archive();
   if(typeof to==='object')s.client=structuredClone(to);
   else s.client=client(++s.serial,to==='me'?api.readRoom('dress-up')?.look?.wear:undefined);
   gesture=null;undo=[];showWall=false;held=null;api.sound('giggle');settle(receipt)
 }
 function controls(){
   const v=s.client;
   const nav:Button[]=[['Undo','↶',()=>{if(undo.length){s.client=undo.pop()!;api.sound('clip');settle()}}],
     ['Turn chair','🔄',()=>{v.back=!v.back;api.sound('comb');settle()}],
     ['Take portrait','📷',()=>{const receipt=archive(true);undo=[];api.sound('shutter');burst(510,352);settle(receipt)}],
     ['Portrait wall','🖼️',()=>{showWall=!showWall;controls()},showWall],
     ['New client','🪑',()=>change('new')],['My doll','👧',()=>change('me')],['Grown-up download','📥',photo]];
   const tools:Button[]=[],a:Button[]=[];
   if(showWall){
     tools.push(['Back','↩',()=>{showWall=false;controls()}]);
     s.wall.slice().reverse().forEach((v,i)=>a.push(['Portrait '+(s.wall.length-i),g=>local(g,-68,-22,.25,()=>portrait(g,v,1)),()=>change(v)]));
     if(!a.length)a.push(['First picture','📷',()=>{const r=archive(true);undo=[];settle(r)}])
   }else{
     const pick=(k:string)=>{tool=k;api.sound('clip');controls();host.querySelector('.at-items')!.scrollLeft=0};
     for(const k of actions)tools.push([k,art(brush(k)),()=>pick(k),tool===k]);
     if(tool==='dye')for(const color of [...kit.dyes,'rainbow'])a.push([color,color==='rainbow'?'🌈':g=>oval(g,60,60,46,46,color,'#ac674c'),()=>{dye=color;controls()},dye===color]);
     else if(tool==='clips')for(const k of kit.coverage.clips){
       if(k!=='clip-royalDaenggi'||api.owns('salon/royalDaenggi'))a.push([k,art(k),()=>{clip=k;controls()},clip===k])
     }else{
       const task=tasks[v.routine][v.step];
       a.push([task?'Visitor wish':'Happy visitor',task?art(brush(task)):'💖',()=>{if(task)pick(task);else burst()}]);
       const group=actions.indexOf(tool);
       for(const k of actions.slice(group-group%3,group-group%3+3))a.push(['Quick '+k,art(brush(k)),()=>pick(k),tool===k])
     }
   }
   menu(nav,tools,a)
 }
 // Hair ribbons: fixed scalp arc; wet weight, retained comb pull, elastic curl,
 // tie convergence and dryer motion bend independent, sampled strands.
 function ribbon(v:Client,i:number,t:number):Pt[]{
   const r=v.hair[i],u=i/(count-1)*2-1,side=u<0?-1:1;
   const rootX=512+u*152,rootY=131+100*u*u;
   const a:Pt[]=[];
   for(let j=0;j<=18;j++){
     const f=j/18;
     let x=rootX+(side*(161-132*Math.abs(u))+r.shift)*Math.min(1,3*f);
     let y=rootY+f*(r.length+102);
     if(v.back)x=rootX+u*30*f+r.shift*f;
     if(v.tie){
       const k=Math.min(1,f*2);
       x+=(512+u*(v.tie===1?74:34)+(v.tie===2?Math.sin(f*18)*24:0)-x)*k;
       if(v.tie===3)y-=f*r.length*.86;
     }
     x+=Math.sin(f*11+i*.3)*r.curl*f*(1-r.wet*.7);
     if(!r.clip)x+=(3*Math.sin(t*2+i*.3)+(fan>t?Math.sin(i+t*14)*46:0))*f;
     a.push([x,y])
   }
   return a
 }
 function portrait(g:Brush,v:Client,t:number){
   const bun=v.tie===3;
   sprite(g,o['chair-back'],512,469,485,506);
   oval(g,512,317,188,197,v.hair[14].color);
   const hair=(i:number)=>{
     const l=v.hair[i],ps=ribbon(v,i,t),p=ps.at(-1)!;
     stroke(g,ps,'#653f3b',37);stroke(g,ps,l.color,32);
     stroke(g,ps.slice(3,6),l.wet?'#a2cfe5':'#efb581',4);
     if(l.leaf)symbol(g,'🍃',...p,47);
     if(l.glitter)for(const n of [6,11,16])symbol(g,'✨',...ps[n],22+Math.cos(t*4)*4)
   };
   if(!v.back)for(let i=0;i<count;i++)hair(i);
   g.fillStyle='#efb187';g.fillRect(476,416,72,87);
   sprite(g,o.cape,512,556,338,268);
   if(!v.back){
     local(g,102,39,.8,()=>{
       for(const [k,fallback] of [['face','face_round'],['eyes','e_sparkle'],['nose','n_button'],['mouth','m_grin'],['cheeks','b_rosy'],['brows','br_soft']]){
         paint(g,((k==='eyes'&&t%4.2<.12?d.eyes_closed:d[v.wear[k]])??d[fallback]).parts)
       }
       paint(g,d.hf_wispy.parts,v.hair[14].color)
     });
     if(!v.tie)for(const i of [0,1,2,26,27,28])hair(i)
   }else for(let i=0;i<count;i++)hair(i);
   if(bun)oval(g,512,145,79,66,v.hair[14].color,'#804633');
   for(let i=0;i<count;i++){
     const l=v.hair[i],ps=ribbon(v,i,t);
     if(l.clip)sprite(g,o[l.clip],...ps[4],81);
     for(let j=0;j<l.foam;j++){
       const p=ps[1+j];oval(g,p[0]+Math.sin(j*4)*13,p[1],14,14,'#fffdf9','#b2dce6')
     }
   }
 }
 function draw(t:number,dt:number){
   plate(data['@storybook-salon-berry']);
   sprite(c,o['vanity-mirror'],512,354,602,626);
   for(const x of [173,848]){
     sprite(c,o['counter-ledge'],x,553,225,66);
     sprite(c,o[x<500?'bottles-left':'bottles-right'],x,496,214,91)
   }
   oval(c,512,714,235,25,'#bf806a');sprite(c,o['chair-base'],512,634,249,178);
   local(c,0,hop>t?-Math.abs(Math.sin(t*9))*12:0,1,()=>portrait(c,s.client,t));
   const task=tasks[s.client.routine][s.client.step];
   oval(c,789,209,64,64,'#fff8e4','#dd976f');
   if(task)sprite(c,o[brush(task)],789,209,94);
   else symbol(c,'💖',789,209,64);
   for(const p of falling){p.v+=580*dt;p.y+=p.v*dt;stroke(c,[[p.x,p.y],[p.x+10,p.y+20]],p.tint,12)}
   falling=falling.filter(p=>p.y<858);
   if(held){
     const [x,y]=held;
     if(tool==='shower')for(let i=0;i<6;i++)stroke(c,[[x+6*i,y-74],[x-33+i*15,y+Math.sin(t*12+i)*12]],'#82cbe4',5);
     local(c,x+45,y-53,1,()=>sprite(c,o[tool==='clips'?clip:brush(tool)],0,0,136),Math.sin(t*10)*.12)
   }
 }
 const sfx:Record<string,string>={comb:'comb',clips:'clip',scissors:'snip',grow:'magic',shampoo:'squish',shower:'water',towel:'rub',dryer:'dryer',curler:'sizzle',straightener:'sizzle',dye:'spray',glitter:'chime'};
 function touch(k:string,x:number,y:number){
   if(showWall)return;
   const v=s.client;
   if(k==='cancel'){
     if(gesture)s.client=gesture;gesture=null;held=null;return
   }
   if(k==='start'){
     if(within(x,y,789,209,68)){tool=tasks[v.routine][v.step]??tool;controls();return}
     gesture=structuredClone(v);used.clear();last=[x,y];api.sound(sfx[tool])
   }
   if(!gesture)return;
   held=[x,y];
   const hits=v.hair.map((l,i)=>{
     const ps=ribbon(v,i,clock()),ds=ps.map(p=>Math.hypot(p[0]-x,p[1]-y));
     const min=Math.min(...ds);
     return {i,l,min,j:ds.indexOf(min)}
   }).filter(h=>h.min<(tool==='dryer'||tool==='shower'?110:56)).sort((a,b)=>a.min-b.min);
   for(const {i,l,j} of hits.slice(0,tool==='clips'?1:tool==='scissors'?5:9)){
     if(tool==='clips'&&used.size)break;
     if(used.has(i)&&tool!=='comb')continue;
     const old=JSON.stringify(l);
     switch(tool){
       case 'comb':l.leaf=false;l.shift=limit(l.shift+(x-last[0])*.6,-56,56);l.curl=Math.max(0,l.curl-6);record(tool);break;
       case 'clips':
         l.clip=l.clip===clip&&clip!=='clip-scrunchie'?'':clip;
         if(clip==='clip-scrunchie'){v.tie=(v.tie+1)%4;if(v.tie>=2)find('updoArtist');if(!v.tie)l.clip=''}
         if(l.clip)record('clips');break;
       case 'scissors':{
         const n=limit(l.length*j/18-17,35,l.length);
         if(n<l.length){falling.push({x:x+i*2-24,y,v:38,tint:l.color});l.length=n;find('firstCut')}
         break
       }
       case 'grow':l.length=Math.min(340,l.length+80);break;
       case 'shampoo':l.foam=Math.min(8,l.foam+4);break;
       case 'shower':l.foam=0;l.wet=1;l.glitter=false;record(tool);break;
       case 'towel':l.foam=0;l.wet=Math.max(0,l.wet-.66);break;
       case 'dryer':fan=clock()+1.3;l.wet=0;l.shift=limit((x-512)*.22,-45,45);break;
       case 'curler':l.curl=limit(l.curl+17,0,40);break;
       case 'straightener':l.curl=0;l.shift=0;break;
       case 'dye':l.color=dye==='rainbow'?kit.dyes[i%10]:dye;if(dye==='rainbow')find('rainbowStylist');break;
       case 'glitter':l.glitter=true;find('sparkleCrown');break
     }
     used.add(i);if(JSON.stringify(l)!==old)v.changed=true
   }
   last=[x,y];
   if(k==='end'){
     if(used.size){
       if(v.hair.reduce((n,l)=>n+l.foam,0)>=10)find('bubbleWash');
       undo.push(gesture);if(undo.length>30)undo.shift();burst(x,y,tool==='shower'?'💧':'✨');settle()
     }
     gesture=null;held=null
   }
 }
 controls();
 return play(draw,touch,()=>{gesture=null;held=null;undo=[];s=api.read()??fresh();controls()})
}
