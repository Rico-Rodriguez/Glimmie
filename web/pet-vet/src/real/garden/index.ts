import type {RealApi} from '../api';
import {room,btn,pos,page,int,uid,uuid,words,clamp} from '../sunlit';
import './style.css';

const plants='sunflower tulip daisy lavender carrot tomato strawberry pumpkin starlightRose cottonSunflower moonberryTulip rainbowLavender crystalPumpkin sparkleBerryVine'.split(' ');
const rare='pinkSunflower blueTulip glowDaisy pinkLavender purpleCarrot goldTomato whiteStrawberry giantPumpkin'.split(' ');
const guests='bunny frog snail hedgehog bluebird owl hummingbird'.split(' ');
const decor='pinwheel lantern mushroom flamingo birdbath birdhouse bunny flag crystal rainbow unicorn lotus'.split(' ');
const weather=['sun','rain','wind','night'];
const pairs=[[1,2],[3,0],[1,6],[2,3],[7,2],[6,5]];
const durations=[5.4,3.4,3,4.2,2.6,4.8,3.8,6,4,5.4,3.6,4.2,6,4.6];
const yields=[1,1,2,2,1,3,3,1,1,1,1,2,1,3];
const harvest=['Snip','Snip','Snip','Snip','Pull','Shake','Shake','Water','Snip','Snip','Snip','Snip','Water','Shake'];
const flower=(i:number)=>i<4||i>=8&&i<12;
const styles=['#FF7CA8','#FFD654','#7EC8FF','#BC9CFF','#6FDAB8'];
const variants=['#FF8CC6','#4FC3F7','#A8F5FF','#FF7EC8','#8E4FD8','#FFC21E','#FFF1EA','#FF9A2E'];
type Plot={k:number;time:number;water:number;left:number;special:boolean;dug:boolean};
type Goods={k:number;special:boolean};
type Order={id:string;want:number;guest:number;items:Goods[];wrap:number;ribbon:number};
type State={version:1;station:string;tool:string;seed:number;plots:Plot[];weather:number;harvests:number;basket:Goods[];finds:string[];seeds:number[];order:Order;sent:Order[];visitor:number;yard:{k:number;x:number}[]};
const soil=():Plot=>({k:-1,time:0,water:0,left:0,special:false,dug:false});
const order=(i:number):Order=>({id:uid(),want:[0,4,2,6,1,7,3,5][i%8],guest:i%7,items:[],wrap:0,ribbon:0});
const fresh=():State=>({version:1,station:'bed',tool:'dig',seed:0,plots:Array.from({length:6},soil),weather:0,harvests:0,basket:[],finds:[],seeds:[],order:order(0),sent:[],visitor:-1,yard:[]});
const goods=(g:Goods)=>!!g&&int(g.k,0,13)&&typeof g.special==='boolean';
const validOrder=(o:Order)=>!!o&&uuid(o.id)&&int(o.guest,0,6)&&int(o.want,0,13)&&int(o.wrap,0,4)&&int(o.ribbon,0,4)&&Array.isArray(o.items)&&o.items.length<=3&&o.items.every(goods);
export function valid(v:unknown):boolean{
  const s=v as State;
  return !!s&&s.version===1&&['bed','stand','album'].includes(s.station)&&['dig','water','seed','decor','style','paper','basket'].includes(s.tool)&&int(s.seed,0,13)&&
    Array.isArray(s.plots)&&s.plots.length===6&&s.plots.every(q=>!!q&&int(q.k,-1,13)&&Number.isFinite(q.time)&&q.time>=0&&q.time<=6&&Number.isFinite(q.water)&&q.water>=0&&q.water<=6&&int(q.left,0,3)&&typeof q.dug==='boolean'&&typeof q.special==='boolean')&&
    int(s.weather,0,3)&&int(s.harvests,0,1e8)&&int(s.visitor,-1,6)&&Array.isArray(s.finds)&&s.finds.every(v=>rare.includes(v)||guests.includes(v))&&Array.isArray(s.seeds)&&s.seeds.every(k=>int(k,8,13))&&
    Array.isArray(s.basket)&&s.basket.every(goods)&&validOrder(s.order)&&Array.isArray(s.sent)&&s.sent.every(validOrder)&&Array.isArray(s.yard)&&s.yard.length<=8&&s.yard.every(q=>!!q&&int(q.k,0,11)&&Number.isFinite(q.x)&&q.x>=5&&q.x<=95);
}
export async function mount(host:HTMLElement,api:RealApi){
 const r=await room(host,api,'garden',fresh,valid),{pic,plate}=r;
 let p=0,note='',preview=-1;
 const spr=(i:number,special=false)=>pic((i>=8?'hybrid_':'plant_')+plants[i],special?variants[i]:'');
 const art=(g:Goods)=>spr(g.k,g.special);
 const layer=(body:string,x:number,bottom:number,w:number,h:number,cls='')=>'<div class="sn-float '+cls+'" style="'+pos(x,bottom-h/2,w,h)+'">'+body+'</div>';
 const colors=(wrap:number,trim:number)=>'--room-wrap:'+styles[wrap]+';--room-jam:'+styles[wrap]+
   ';--room-ribbon:'+styles[trim]+';--room-lid:'+styles[trim]+';--room-stripe:color-mix(in srgb,'+styles[trim]+' 60%,#713553)';
 const product=(o:Order)=>{
   const bouquet=flower(o.items[0]?.k??o.want);
   const items=o.items.map((g,i)=>layer(art(g),50+(i-(o.items.length-1)/2)*(bouquet?20:10),
     bouquet?60:78,bouquet?32:15,bouquet?54:19)).join('');
   return '<div class="gd-craft" style="'+colors(o.wrap,o.ribbon)+'">'+
     (bouquet?items+layer(pic('farmstand_wrapPaper'),50,92,64,55)+layer(pic('farmstand_ribbon'),50,80,45,24):
       layer(pic('farmstand_jamJar'),50,96,68,72)+items)+'</div>';
 };
 function hint(s:State){
   if(s.plots.some(q=>q.k>=0&&q.time>=durations[q.k]))return 'Tap to harvest';
   if(s.tool==='seed')return 'Plant '+words(plants[s.seed]);
   if(s.tool==='decor')return 'Drag to move · Tap to remove';
   if(s.plots.some(q=>q.k>=0))return 'Water a plant';
   return 'Dig a spot';
 }
 function view(s:State){
   const o=s.order;
   if(s.station==='album')return plate('backyard')+'<main class="sn-menu">'+btn('stand','Return to market','↶')+
     (preview<0?page(s.sent.map((sale,i)=>btn('preview:'+i,'View gift '+(i+1),product(sale))),p):product(s.sent[preview])+btn('album','All gifts'))+'</main>';
   if(s.station==='stand'){
     const style=s.tool==='style'||s.tool==='paper';
     const items=style?styles.map((_,i)=>btn('wrap:'+i,'Choose color '+(i+1),pic(s.tool==='style'?'farmstand_ribbon':'farmstand_wrapPaper'),
         i===(s.tool==='style'?o.ribbon:o.wrap)?'sn-on':'',colors(i,i))):
       s.basket.map((g,i)=>btn('use:'+i,'Add '+words(plants[g.k]),art(g),'sn-touch'));
     return '<main class="sn-stage gd">'+plate('backyard')+layer(pic('visitor_'+guests[o.guest]),22,73,36,46,'gd-bob')+
       '<div class="gd-want">'+spr(o.want)+'</div><div class="gd-counter"></div>'+product(o)+
       (o.items.length?btn('serve','Give to visitor',pic('fx_heart'),'sn-float',pos(84,76,16,17)):'')+'</main>'+
       '<aside class="sn-tools"><div class="sn-note" role="status">'+(note||'Make a gift')+' · '+o.items.length+'/3</div>'+
       '<div class="sn-row">'+btn('basket','Basket',pic('farmstand_basket'))+btn('paper','Paper or jar',pic('farmstand_wrapPaper'))+btn('style','Ribbon or lid',pic('farmstand_ribbon'))+(o.items.length?btn('undo','Return item','↶'):'')+'</div>'+
       (items.length?page(items,p):o.items.length?'':btn('bed','Grow something'))+'<div class="sn-row">'+btn('bed','Garden',pic('tool_shovel'))+(s.sent.length?btn('album','Saved gifts','★ '+s.sent.length):'')+'</div></aside>';
   }
   const options=s.tool==='seed'?[0,1,2,3,4,5,6,7,...s.seeds].map(i=>btn('seed:'+i,'Plant '+words(plants[i]),spr(i),'sn-touch '+(s.seed===i?'sn-on':''))):
     s.tool==='decor'?decor.map((k,i)=>i<8||api.owns('garden/'+k)?btn('decor:'+i,'Place '+k,pic('decor_'+k),'sn-touch'):'').filter(Boolean):[];
   const zones=s.plots.map((q,i)=>{
     const growth=q.k<0?0:q.time/durations[q.k],ripe=growth>=1;
     const body=q.k<0?(q.dug?pic('tool_seedPacket'):'<i class="gd-hole">+</i>'):ripe?spr(q.k,q.special):
       pic(growth<.25?'growth_sprout':growth<.65?'growth_seedling':'growth_bud');
     const goal=q.k<0?(q.dug?'Sow':'Dig'):ripe?harvest[q.k]+' '+plants[q.k]:'Water '+plants[q.k];
     const h=q.k<0?15:ripe?[39,26,24,26,19,33,18,19][q.k]||30:16+10*growth;
     return btn('plot:'+i,goal+' plot '+(i+1),body+(q.k>=0&&!ripe?'<progress max="1" value="'+growth+'"></progress>':''),
       'sn-float sn-touch gd-plant '+(ripe?'gd-ripe':''),pos(11.33+i*12.5,66-h/2,12.3,h));
   }).join('');
   return '<main class="sn-stage gd">'+plate('backyard')+'<div class="gd-dirt"></div>'+
    s.yard.map((d,i)=>btn('relocate:'+i,'Move '+decor[d.k],pic('decor_'+d.k),'sn-float sn-touch',pos(d.x,43,12,19))).join('')+
    zones+btn('weather','Weather '+weather[s.weather],pic(['fx_sun','fx_raindrop','fx_leaf','fx_moon'][s.weather]),'sn-float gd-bob',pos(18,18,14,14))+
    (s.weather===1?Array.from({length:8},(_,i)=>layer(pic('fx_raindrop'),10+i*11,30+i%3*9,3,5,'gd-rain')).join(''):'')+
    (s.visitor>=0?btn('visit','Meet '+guests[s.visitor],pic('visitor_'+guests[s.visitor]),'sn-float gd-bob',pos(88,67,19,27)):'')+
    btn('basketStand','Farmstand',pic('farmstand_basket')+'<b>'+s.basket.length+'</b>','sn-float',pos(15,86,19,20))+
    s.basket.slice(-4).map((g,i)=>layer(art(g),31+i*10,92,10,15)).join('')+'</main>'+
    '<aside class="sn-tools"><div class="sn-note" role="status">'+(note||hint(s))+'</div><div class="sn-row">'+
    ['dig','seed','water','decor'].map((k,i)=>btn(k,['Dig','Seeds','Water','Garden decorations'][i],pic(['tool_shovel','tool_seedPacket','tool_can','tool_decorTray'][i]),s.tool===k?'sn-on':'')).join('')+'</div>'+
    (options.length?page(options,p):btn('rain','Water all',pic('tool_can')+'<span>Water all</span>','gd-can'))+
    btn('stand','Open farmstand','Market · '+s.basket.length)+'</aside>';
 }
 function tick(s:State,dt:number){
   for(const q of s.plots)if(q.k>=0&&q.water>0&&q.time<durations[q.k]){
     const delta=Math.min(q.water,dt);q.time=Math.min(durations[q.k],q.time+delta);q.water-=delta;
   }
 }
 const stop=r.start(view,(key,s,h)=>{
   const [k,arg]=key.split(':'),n=Number(arg);
   note='';let sound='pat',award;
   if(k==='page'){p=n;r.render();return;}
   if(k==='preview'){preview=n;r.render();return;}
   if(k==='basketStand'||k==='menu'||k==='bed'||k==='stand'||k==='album'){
     s.station=k==='stand'||k==='basketStand'?'stand':k==='album'?'album':'bed';s.tool=s.station==='bed'?'dig':'basket';p=0;preview=-1;
   }else if(['basket','style','paper','dig','water'].includes(k)||(['seed','decor'].includes(k)&&arg===undefined)){
     s.tool=k;p=0;
     note=k==='seed'?'Choose a seed':k==='water'?'Water a plant':'';
   }else if(k==='weather'||k==='rain'){
     s.weather=k==='rain'?1:(s.weather+1)%4;
     if(s.weather===1){for(const q of s.plots)if(q.k>=0)q.water=6;tick(s,1);sound='rain';}
     else sound=['chirp','rain','wind','crickets'][s.weather];
   }else if(k==='decor'||k==='relocate'){
     if(k==='relocate'&&!h.drag){s.yard.splice(n,1);}
     else if(k==='relocate')s.yard[n].x=clamp(h.x,5,95);
     else if(s.yard.length<8)s.yard.push({k:n,x:h.drag?clamp(h.x,5,95):10+s.yard.length*11});
     else note='Tap a decoration to make space';
     sound='plunk';
   }else if(k==='visit'){
     const found=guests[s.visitor];if(!s.finds.includes(found))s.finds.push(found);
     s.visitor=-1;sound='chirp';
   }else if(k==='seed'||k==='plot'){
     const index=k==='seed'?Math.round((h.x-11.33)/12.5):n;
     if(k==='seed'){s.seed=n;s.tool='seed';note='Choose an empty plot';sound='seeds';}
     if(k==='plot'||h.drag&&index>=0&&index<6&&h.y>30&&h.y<82){
       const q=s.plots[index];
       if(q.k<0){
         if(!q.dug&&s.tool!=='seed'){q.dug=true;s.tool='seed';note='Choose a seed';sound='dig';}
         else {q.dug=true;q.k=s.seed;q.left=yields[q.k];s.tool='water';note='Give it water';sound='seeds';}
       }else if(q.time<durations[q.k]){
         q.water=6;q.time=Math.min(durations[q.k],q.time+Math.max(2.6,h.hold/400));sound='water';note=q.time>=durations[q.k]?harvest[q.k]+' or tap':'Watch it grow';
         if(s.weather===3&&q.k<8)q.special=true;
       }else{
         if(h.drag){
           const kind=harvest[q.k];
           if(kind==='Pull'&&h.y>50||kind==='Snip'&&Math.abs(h.x-(11.33+index*12.5))<4||kind==='Shake'&&h.distance<80||kind==='Water'&&s.tool!=='water'){
             note=kind+' or tap to harvest';api.sound('rustle');r.render();return;
           }
         }
         s.basket.push({k:q.k,special:q.special});s.harvests++;
         if(q.special&&!s.finds.includes(rare[q.k]))s.finds.push(rare[q.k]);
         for(const j of [index-1,index+1]){
           const other=s.plots[j];if(!other||other.k<0||other.time<durations[other.k])continue;
           const pair=pairs.findIndex(v=>v.includes(other.k)&&v.includes(q.k)&&other.k!==q.k);
           if(pair>=0&&!s.seeds.includes(8+pair)){s.seeds.push(8+pair);note='New hybrid seed!';}
         }
         s.visitor=(s.harvests-1)%guests.length;
         if(--q.left===0)s.plots[index]=soil();
         sound=harvest[q.k]==='Shake'?'rustle':harvest[q.k]==='Water'?'splash':'pluck';
       }
     }
   }else if(k==='use'){
     if(s.order.items.length<3){s.order.items.push(s.basket.splice(n,1)[0]);sound='basket';}
     else note='Your gift is full';
   }else if(k==='undo'){s.basket.push(s.order.items.pop()!);}
   else if(k==='wrap'){if(s.tool==='style')s.order.ribbon=n;else s.order.wrap=n;}
   else if(k==='serve'&&s.order.items.length){
     const o=s.order,stars=o.items.some(g=>g.k===o.want)?3:o.items.some(g=>flower(g.k)===flower(o.want))?2:1;
     award={id:o.id,amount:2+stars};s.sent.push(o);s.order=order(s.sent.length);s.tool='basket';sound='chirp';note='★'.repeat(stars);p=0;
   }else return;
   void r.save(s,sound,award);
 });
 const timer=setInterval(()=>{
   const v=r.state();if(document.hidden||!r.idle()||v.station!=='bed'||!v.plots.some(q=>q.k>=0&&q.water>0&&q.time<durations[q.k]))return;
   const next=structuredClone(v);tick(next,.5);
   if(next.plots.some((q,i)=>q.k>=0&&q.time>=durations[q.k]&&v.plots[i].time<q.time))note='Ready to harvest';
   void r.save(next,'');
 },500);
 return ()=>{clearInterval(timer);stop();};
}
