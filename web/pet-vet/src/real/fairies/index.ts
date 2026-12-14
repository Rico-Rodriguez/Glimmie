import type {RealApi} from '../api';
import {atelier,local,oval,paint,sprite,stroke,symbol,limit,within,validPt,type Button,type Pt,type Brush} from '../atelier';
type Mark={color:string;stamp:string;p:Pt[];glitter:boolean};
type Actor={id:string;x:number;y:number;wish:string;spot:string};
const wishes=['dance','snack','bubbles','swing','sleep','wingSalon','pixieTea'];
const places:Record<string,[number,number,string]>={danceStage:[512,464,'dance'],rainbowSwing:[778,309,'swing'],cloudBed:[250,304,'sleep'],teacupBath:[260,544,'bubbles'],treatTable:[758,551,'snack']};
const ids='heart star berry cloud ribbon moon melody peach dewdrop honey blossom silk'.split(' ').map(k=>'fairy-'+k);
const colors=['#db628f','#ffa44c','#f7cd46','#57b894','#6498df','#9863c8'];
const finds=['firstFairy','wandMagic','musicChime','compactParty','rainbowCollection','silkFairy'];
const actor=(id:string,x:number,y:number,wish:string):Actor=>({id,x,y,wish,spot:''});
const emptyTea=()=>({id:ids[0],n:0,nectar:'',fill:0,stars:[] as string[],treat:'',score:0});
function initial(){return {
 room:'stage',selected:ids[0],pin:'',night:false,guests:[actor(ids[0],512,301,'dance'),actor(ids[2],354,481,'bubbles'),actor(ids[5],684,398,'pixieTea')],
 wings:{} as Record<string,Mark[]>,wand:['shaft-pearlPink','topper-heartGem','ribbon-roseSilk'],tea:emptyTea(),finds:[] as string[],wishes:0
}}
const word=(k:any)=>typeof k==='string'&&/^[a-zA-Z0-9-]*$/.test(k);
export function valid(value:unknown):boolean{
 const s=value as any,t=s?.tea;
 return !!(t&&ids.includes(t.id)&&[t.nectar,t.treat].every(word)&&Array.isArray(t.stars)&&t.stars.every(word)&&Number.isInteger(t.n)&&t.n>=0&&Number.isFinite(t.fill)&&t.fill>=0&&t.fill<=1&&Number.isInteger(t.score)&&t.score>=0&&t.score<=3&&
 ['stage','salon','teaTable','wand'].includes(s.room)&&ids.includes(s.selected)&&(!s.pin||ids.includes(s.pin))&&Number.isInteger(s.wishes)&&typeof s.night==='boolean'&&
 Array.isArray(s.guests)&&s.guests.length<=12&&s.guests.every((a:Actor)=>ids.includes(a?.id)&&[a.x,a.y].every(Number.isFinite)&&word(a.spot)&&word(a.wish))&&
 Array.isArray(s.wand)&&s.wand.length===3&&s.wand.every(word)&&Array.isArray(s.finds)&&s.finds.every((k:string)=>finds.includes(k))&&
 s.wings&&Object.keys(s.wings).every(k=>ids.includes(k)&&Array.isArray(s.wings[k])&&s.wings[k].length<=128&&s.wings[k].every((v:Mark)=>colors.includes(v?.color)&&word(v.stamp)&&Array.isArray(v.p)&&v.p.length<=500&&v.p.every(validPt))));
}
export async function mount(root:HTMLElement,api:RealApi){
 const {c,data,play,save,plate,burst,menu,host}=await atelier(root,api,'fairies',['fairies','@fairies-berry']);
 const kit=data.fairies,o=kit.items,G=kit.coverage;
 let s:ReturnType<typeof initial>=api.read()??initial(),ink=colors[0],tool='brush',tab=0;
 let live:Mark|null=null,carried:Actor|null=null,entry:Pt=[0,0],undo:Mark[][]=[],wave=0,dance=0,spout=0,transform=0,creditAt=-100;
 const clock=()=>performance.now()/1000;
 const art=(id:string)=>(g:Brush)=>sprite(g,o[id],60,60,110);
 function find(k:string){if(!s.finds.includes(k)){s.finds.push(k);burst(486,223,'⭐')}}
 function commit(n=0){void save(s,n);controls()}
 const marks=()=>s.wings[s.selected]??=[];
 const owned=(k:string)=>api.owns('fairies/'+k);
 function visit(k:string){
   if(k==='teaTable'&&!s.tea.fill&&!s.tea.stars.length&&!s.tea.treat&&!s.tea.score)s.tea.id=s.selected;
   s.room=k;api.sound('flip');commit();host.querySelector('.at-items')!.scrollLeft=0
 }
 function match(id:string,w:string){
   const a=s.guests.find(x=>x.id===id&&x.wish===w);
   if(!a)return 0;
   a.wish=wishes[(wishes.indexOf(w)+1)%wishes.length];
   burst(a.x,a.y,'💖');s.wishes++;
   if(clock()-creditAt<3)return 0;
   creditAt=clock();return 2
 }
 function choose(id:string){
   s.selected=id;undo=[];
   if(!s.guests.some(g=>g.id===id)){
     s.guests.push(actor(id,400+Math.random()*244,310+Math.random()*140,wishes[ids.indexOf(id)%wishes.length]));
     if(s.guests.length>=3)find('compactParty')
   }
   api.sound('ding');commit()
 }
 function party(){
   dance=clock()+3;burst(512,305,'🎵');api.sound('note3');find('musicChime');
   if(s.guests.length>=3)find('compactParty');
   let coins=0;for(const a of s.guests)coins+=match(a.id,'dance');commit(coins)
 }
 const stars=['sunbeam','pixieMint','rainbowPrism','cloudPearl'].map(k=>'sugarStar-'+k);
 const treats=['macaron','bungeoppang','berryTart','hwajeon'].map(k=>'treat-'+k);
 function order(){
   const q=s.tea,i=ids.indexOf(q.id),n=q.n;
   return [G.teapot[(i+n)%4],stars[(i*2+n)%4],treats[(i+3*n)%4]]
 }
 function pour(id:string){
   const q=s.tea;if(q.score)return;
   if(q.nectar!==id)q.fill=0;q.nectar=id;q.fill=Math.min(1,q.fill+.5);spout=clock()+.8;
   api.sound('bubble');commit()
 }
 function serve(){
   const q=s.tea;
   if(q.score){s.tea={...emptyTea(),n:q.n+1,id:s.selected};commit();return}
   if(q.fill<1){burst(469,414,'💧');return}
   const [n,a,t]=order(),matches=Number(q.nectar===n)+Number(q.stars.includes(a))+Number(q.treat===t);
   q.score=matches===3?3:matches?2:1;
   if(q.id==='fairy-silk')find('silkFairy');
   transform=clock()+10;api.sound('sparkle');burst(371,323);
   commit(2+q.score+match(q.id,'pixieTea'))
 }
 function magic(x:number,y:number){
   find('wandMagic');if(s.selected==='fairy-silk')find('silkFairy');
   wave=clock()+1.4;api.sound('sparkle');burst(x,y);commit()
 }
 function controls(){
   const nav:Button[]=['stage','salon','teaTable'].map(k=>[k,art('stationIcon-'+k),()=>visit(k),s.room===k]);
   nav.push(['wand',art('tool-wandBuilder'),()=>visit('wand'),s.room==='wand'],['Pin companion','📌',()=>{s.pin=s.pin===s.selected?'':s.selected;api.sound('ding');commit()},s.pin===s.selected]);
   const a:Button[]=[],tools:Button[]=[];
   if(s.room==='stage'){
     for(const id of ids)a.push([id,art(id),()=>choose(id),id===s.selected]);
     tools.push(['Night',s.night?'☀️':'🌙',()=>{s.night=!s.night;commit()},s.night],['Dance party','🎶',party],['Return friend','🧺',()=>{s.guests=s.guests.filter(g=>g.id!==s.selected);commit()}]);
     if(owned('carousel'))tools.push(['Carousel','🎠',()=>{s.guests.slice(0,3).forEach(g=>g.spot='carousel');party()}])
   }else if(s.room==='salon'){
     for(const color of colors)a.push([color,g=>oval(g,60,60,46,46,color),()=>{tool='brush';ink=color;controls()},tool==='brush'&&ink===color]);
     for(const stamp of G.stamp)a.push([stamp,art(stamp),()=>{tool=stamp;controls()},tool===stamp]);
     for(const [id,name] of [['glitter','glitterBottle'],['wipe','wipeSponge']])tools.push([id,art('tool-'+name),()=>{tool=id;controls()},tool===id]);
     tools.push(['Undo','↶',()=>{if(undo.length){s.wings[s.selected]=undo.pop()!;commit()}}]);
   }else if(s.room==='wand'){
     const parts=['shaft','topper','ribbon'];
     parts.forEach((k,i)=>tools.push([k,art(s.wand[i]),()=>{tab=i;controls()},tab===i]));
     for(const id of G[parts[tab]])a.push([id,art(id),()=>{s.wand[tab]=id;api.sound('ding');commit()},s.wand[tab]===id]);
     tools.push(['Wave','✨',()=>magic(535,295)])
   }else{
     const q=s.tea;
     if(!q.score){
       for(const id of stars)a.push([id,art(id),()=>{if(!q.stars.includes(id))q.stars.push(id);api.sound('bubble');burst(475,452,'⭐');commit()},q.stars.includes(id)]);
       for(const id of treats)a.push([id,art(id),()=>{q.treat=id;api.sound('tap');commit()},q.treat===id]);
       for(const id of G.teapot)tools.push([id,art(id),()=>pour(id),q.nectar===id])
     }
     a.push([q.score?'Next cup':'Serve',q.score?'▶️':art('tea-serveBell'),serve])
   }
   menu(nav,tools,a)
 }
 function wings(id:string,x:number,y:number,w:number,t:number){
   const wing=o[id.replace('fairy-','wing-')],r=wing.artRect;
   local(c,x,y,w/500,()=>{
     sprite(c,wing,0,0,500,368);
     const path=new Path2D(wing.parts[0].d),sc=Math.min(500/r[2],368/r[3]);
     const p=new Path2D();p.addPath(path,new DOMMatrix([sc,0,0,sc,-(r[0]+r[2]/2)*sc,-(r[1]+r[3]/2)*sc]));c.clip(p);
     for(const m of s.wings[id]??[])for(const sign of [-1,1]){
       c.save();c.scale(sign,1);
       if(m.stamp){for(const [a,b] of m.p)sprite(c,o[m.stamp],a,b,56)}
       else if(m.glitter){for(let i=0;i<m.p.length;i+=3)symbol(c,'✨',...m.p[i],24+4*Math.cos(t*6+i))}
       else stroke(c,m.p,m.color,21);
       c.restore()
     }
   })
 }
 function fairy(id:string,x:number,y:number,h:number,t:number){
   const fx=s.tea.id===id&&transform>t;
   if(fx&&s.tea.nectar===G.teapot[1])h*=.71;
   if(fx)for(let i=0;i<6;i++)symbol(c,['✨','⭐','🌈','🫧'][G.teapot.indexOf(s.tea.nectar)],x+Math.cos(i+t)*h*.61,y+Math.sin(i+t)*h*.45,26);
   wings(id,x,y+h*.055,h*(1.44+.08*Math.sin(t*8)),t);
   sprite(c,o[id],x,y,h,h);
 }
 function draw(t:number){
   plate(data['@fairies-berry']);
   if(s.room==='stage'){
     if(s.night){oval(c,512,370,473,299,'#635389','#f5c383');for(let i=0;i<17;i++)symbol(c,'⭐',182+(i*113)%663,195+(i*71)%327,18+Math.sin(t+i)*5)}
     if(owned('chandelier'))symbol(c,'🌟',512,138,78);
     for(const [id,[x,y]] of Object.entries(places)){
       oval(c,x,y+53,100,13,'#c18675');sprite(c,o['station-'+id],x,y,210,164);
     }
     for(const [i,a] of s.guests.entries()){
       if(carried!==a){
         if(a.spot==='carousel'){a.x=512+Math.cos(t+i*2.09)*202;a.y=398+Math.sin(t+i*2.09)*88}
         else if(a.spot==='rainbowSwing')a.x=778+Math.sin(t*2)*39;
         // Idle bobbing belongs to the drawing, never to saved coordinates.
       }
       const y=a.y+(dance>t?-Math.abs(Math.sin(t*8+i))*45:Math.sin(t*2+i)*6);
       if(a.id===s.selected)oval(c,a.x,y+69,55,13,'#ffe780','#db985e');
       fairy(a.id,a.x,y,141,t);
       oval(c,a.x+55,y-83,34,34,'#fffae4','#de936f');
       sprite(c,o['wish-'+a.wish],a.x+55,y-83,53)
     }
     if(carried)symbol(c,'🧺',512,661,79)
   }else if(s.room==='salon'){
     oval(c,512,391,365,286,'#ffddbd','#b66c62');
     oval(c,512,391,340,265,'#fff9e6','#f2b678');
     wings(s.selected,512,400,500,t);sprite(c,o[s.selected],512,398,183,213)
   }else if(s.room==='wand'){
     fairy(s.selected,267,408,215,t);
     local(c,560,384,1,()=>{
       sprite(c,o[s.wand[0]],0,44,242,300);
       sprite(c,o[s.wand[2]],-56,148,147);
       sprite(c,o[s.wand[1]],73,-84,193);
     },wave>t?Math.sin(t*11)*.42:0)
   }else{
     const q=s.tea;
     oval(c,512,550,327,91,'#fbc59d','#be7464');oval(c,512,522,330,79,'#fff1ca','#c98070');
     fairy(q.id,302,365+Math.sin(t*2)*8,236,t);
     oval(c,649,501,88,33,'#fffbee','#e69fa2');if(q.treat)sprite(c,o[q.treat],650,461,120);
     oval(c,529,471,43,36,'#fff8e9','#c67766');
     oval(c,454,475,79,61,'#fff7ee','#c57777');
     oval(c,454,439,80,26,'#fff5cf','#be7970');
     if(q.fill)oval(c,454,452-q.fill*11,54+q.fill*18,12+10*q.fill,['#ea8994','#9b8ddb','#f8c052','#83c9aa'][G.teapot.indexOf(q.nectar)]);
     q.stars.forEach((k,i)=>sprite(c,o[k],419+23*i,433+5*Math.sin(t+i),32));
     if(spout>t){stroke(c,[[551,288],[487,333],[454,431]],'#f0b066',12);sprite(c,o[q.nectar],589,276,163)}
     else if(q.score)symbol(c,'⭐'.repeat(q.score),513,196,80);
     else {oval(c,516,185,210,69,'#fffbee','#d98378');order().forEach((v,i)=>sprite(c,o[v],401+i*115,185,97))}
     if(!q.score)for(const [i,p] of G.teapot.entries())sprite(c,o[p],739+127*(i%2),234+128*Math.floor(i/2),108)
   }
 }
 function touch(k:string,x:number,y:number){
   if(k==='cancel'){if(live&&undo.length)s.wings[s.selected]=undo.pop()!;carried=null;live=null;return}
   if(s.room==='stage'){
     if(k==='start'){
       entry=[x,y];carried=[...s.guests].reverse().find(g=>within(x,y,g.x,g.y,82))??null;
       if(carried){s.selected=carried.id;undo=[];carried.spot='';api.sound('pop')}
     }
     if(k==='move'&&carried){carried.x=limit(x,92,936);carried.y=limit(y,152,637)}
     if(k!=='end')return;
     const dragging=!!carried;
     const g=carried??s.guests.find(v=>v.id===s.selected);carried=null;
     if(!g)return;
     if(y>642&&!dragging)return;
     if(y>642){s.guests=s.guests.filter(a=>a!==g);commit();return}
     const at=Object.entries(places).find(([,p])=>within(x,y,p[0],p[1],108));
     if(at){
       const [key,[a,b,wish]]=at;g.spot=key;g.x=a;g.y=b-57;
       if(wish==='dance'){party();return}
       burst(a,b,wish==='bubbles'?'🫧':wish==='snack'?'🍪':wish==='sleep'?'💤':'✨');api.sound(wish==='bubbles'?'bubble':'pop');
       commit(match(g.id,wish))
     }else{if(within(x,y,...entry,18))burst(g.x,g.y,'💗');commit()}
   }else if(s.room==='salon'){
     const p:Pt=[Math.abs(x-512),y-400],ok=p[0]>68&&p[0]<248&&Math.abs(p[1])<184;
     if(k==='start'&&ok){
       if(marks().length>=128&&tool!=='wipe')return;
       undo.push(structuredClone(marks()));if(undo.length>24)undo.shift();
       live={color:ink,stamp:tool.startsWith('stamp-')?tool:'',p:[],glitter:tool==='glitter'};
       if(tool!=='wipe')marks().push(live);api.sound('tap')
     }
     if(!live)return;
     if(ok){
       if(tool==='wipe'){
         s.wings[s.selected]=marks().flatMap(m=>{
           const result:Mark[]=[];let seg:Pt[]=[];
           for(const q of m.p){
             if(within(...q,...p,34)){seg=[];continue}
             if(!seg.length)result.push({...m,p:seg});seg.push(q)
           }
           return result
         }).slice(0,128)
       }else if(live.p.length<500&&(!live.stamp||!live.p.length))live.p.push(p)
     }
     if(k==='end'){
       live=null;
       if(tool!=='wipe'){
         find('firstFairy');if(s.selected==='fairy-silk')find('silkFairy');
         if(new Set(marks().filter(m=>!m.glitter&&!m.stamp).map(m=>m.color)).size>=3||Object.values(s.wings).filter(v=>v.length).length>=3)find('rainbowCollection');
         commit(match(s.selected,'wingSalon'))
       }else commit()
     }
   }else if(s.room==='wand'&&k==='end')magic(x,y);
   else if(s.room==='teaTable'){
     if(k==='start')entry=[x,y];
     if(k==='end'){
       const i=G.teapot.findIndex((_:string,i:number)=>within(...entry,739+127*(i%2),234+128*Math.floor(i/2),66));
       if(i>=0)pour(G.teapot[i]);else if(within(x,y,454,460,101))serve()
     }
   }
 }
 controls();
 return play(draw,touch,()=>{s=api.read()??initial();undo=[];live=null;carried=null;controls()})
}
