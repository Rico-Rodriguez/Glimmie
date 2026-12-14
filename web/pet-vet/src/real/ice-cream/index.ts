import type {RealApi} from '../api';
import {room,btn,pos,page,int,uuid,uid,words,clamp} from '../sunlit';
import './style.css';

const stations=['scoop','soft','smoothie','bingsu'];
const customers=['bunny','kitty','bear','puppy','panda','fox','piggy','frog'];
const bases=['waffle','choco','cup','glass','bowl'];
const flavors=['vanilla','chocolate','strawberry','mint','blueberry','mango'];
const soft=['vanilla','chocolate','twist','strawberry'];
const fruit=['strawberry','banana','blueberry','mango','kiwi','ice'];
const tops='sprinkles chocoSauce berrySauce whip cherry wafer straw redBean mangoCubes strawberries injeolmi condensedMilk'.split(' ');
const stickers='scoopMaster swirlStar smoothiePop bingsuSnow rainbowSundae happyParlor'.split(' ');
const random=(n:number)=>Math.floor(Math.random()*n);
type Wish={guest:number;kind:number;base:number;flavors:number[];top:number};
type Build={kind:number;base:number;scoops:{k:number;x:number}[];soft:number;rope:number;fruit:number[];blend:number;fill:number;snow:number;tops:{k:number;x:number;y:number}[]};
type Sale={id:string;stars:number;build:Build;wish:Wish};
type State={version:1;id:string;wish:Wish;drafts:Build[];station:number;view:string;served:Sale[];finds:string[];hearts:number};
const empty=(kind:number):Build=>({kind,base:[0,0,3,4][kind],scoops:[],soft:0,rope:0,fruit:[],blend:0,fill:0,snow:0,tops:[]});
function wish(last=-1):Wish{
 if(last<0)return {guest:2,kind:0,base:0,flavors:[2],top:4};
 const kind=random(4),n=[6,4,5,4][kind],f=random(n),choices=[[0,1,2,3,4,5],[0,1,2,4,5],[3,6,4,0],[11,11,7,8,9,10].filter(k=>k!==f+7)][kind];
 return {guest:(last+1+random(7))%8,kind,base:kind<2?random(3):kind+1,flavors:[f,...((kind===0||kind===2)&&random(2)?[(f+1+random(n-1))%n]:[])],top:choices[random(choices.length)]};
}
const fresh=():State=>({version:1,id:uid(),wish:wish(),drafts:[0,1,2,3].map(empty),station:0,view:'work',served:[],finds:[],hearts:0});
const unit=(v:number)=>Number.isFinite(v)&&v>=0&&v<=1;
const buildOK=(b:Build)=>!!b&&int(b.kind,0,3)&&(b.kind<2?int(b.base,0,2):b.base===b.kind+1)&&int(b.soft,0,3)&&
 [b.rope,b.blend,b.fill,b.snow].every(unit)&&Array.isArray(b.fruit)&&b.fruit.length<=16&&b.fruit.every(n=>int(n,0,5))&&
 Array.isArray(b.scoops)&&b.scoops.length<=4&&b.scoops.every(d=>!!d&&int(d.k,0,5)&&unit(d.x))&&
 Array.isArray(b.tops)&&b.tops.length<=48&&b.tops.every(d=>!!d&&int(d.k,0,11)&&unit(d.x)&&unit(d.y));
const wishOK=(o:Wish)=>!!o&&int(o.guest,0,7)&&int(o.kind,0,3)&&int(o.base,0,4)&&int(o.top,0,11)&&Array.isArray(o.flavors)&&int(o.flavors.length,1,2)&&o.flavors.every(n=>int(n,0,[5,3,4,3][o.kind]));
export function valid(v:unknown):boolean{
 const s=v as State;
 return !!s&&s.version===1&&uuid(s.id)&&wishOK(s.wish)&&Array.isArray(s.drafts)&&s.drafts.length===4&&s.drafts.every((d,i)=>buildOK(d)&&d.kind===i)&&
  int(s.station,0,3)&&['work','tops','gallery','happy'].includes(s.view)&&int(s.hearts,0,1e8)&&Array.isArray(s.finds)&&s.finds.every(v=>stickers.includes(v))&&
  Array.isArray(s.served)&&s.served.every(t=>!!t&&uuid(t.id)&&int(t.stars,1,3)&&buildOK(t.build)&&wishOK(t.wish))&&
  (s.view!=='happy'||s.served[0]?.id===s.id);
}
const ready=(b:Build)=>b.scoops.length>0||b.rope>.2||b.fill>.25||b.snow>=.3;
function score(b:Build,w:Wish){
 const base=b.kind===w.kind&&b.base===w.base&&(b.kind!==3||b.snow>=.4);
 const flavor=b.kind===w.kind&&w.flavors.every(k=>b.kind===0?b.scoops.some(v=>v.k===k):b.kind===1?b.soft===k:
 b.kind===2?b.fruit.filter(i=>i===k).length/Math.max(1,b.fruit.filter(i=>i!==5).length)>.1:b.tops.some(d=>d.k===k+7));
 return [base,flavor,b.tops.some(d=>d.k===w.top)];
}
export async function mount(host:HTMLElement,api:RealApi){
 const r=await room(host,api,'ice-cream',fresh,valid),{plate,pic,info}=r;
 let p=0,preview=-1,confirm=false,note='';
 const layer=(body:string,x:number,y:number,w:number,h:number,cls='')=>'<i class="sn-float '+cls+'" style="'+pos(x,y,w,h)+'">'+body+'</i>';
 const taste=(k:number,n:number)=>pic(['scoop_'+flavors[n],'swirl_'+soft[n],'fruit_'+fruit[n],'top_'+tops[n+7]][k]);
 const topping=(k:number)=>pic('top_'+tops[k]);
 function dish(b:Build){
   const cup=b.base===2||b.base===4,baseTop=cup?78:62;
   let body='';
   if(b.kind===2){
     const recipe=b.fruit.filter(f=>f!==5);
     const color=info.tints.fruit[recipe[0]??0];
     if(b.fill)body+='<div class="ic-drink" style="height:'+b.fill*33+'%;background:'+color+'"></div>';
     if(!b.fill)body+=b.fruit.map((n,i)=>layer(taste(2,n),39+(i%3)*11,82-Math.floor(i/3)*5,16,13)).join('');
   }
   body+=layer(pic('base_'+bases[b.base]),50,(baseTop+98)/2,cup?69:49,98-baseTop);
   const top=b.kind===0?baseTop-14-b.scoops.length*11:b.kind===1?baseTop-b.rope*36:baseTop-b.snow*28+5;
   if(b.kind===0)body+=b.scoops.map(({k,x},i)=>layer(taste(0,k),50+(x-.5)*23,baseTop-5-i*12,55,24,'sn-land')).join('');
   if(b.kind===1&&b.rope>0)body+=layer(taste(1,b.soft),50,baseTop-b.rope*18+1,64,b.rope*38,'sn-land');
   if(b.kind===3&&b.snow>0){
     const rainbow=api.owns('icecream/rainbowBingsu');
     body+=layer(pic('shape_snowMound'),50,baseTop-b.snow*14+5,72,b.snow*32,rainbow?'sn-land ic-rainbow':'sn-land');
   }
   if(b.base<2&&api.owns('icecream/unicornCone')){
     body+=layer('<svg aria-hidden="true" viewBox="0 0 40 40"><circle cx="20" cy="20" r="18" fill="#fff5fa" stroke="#c88636" stroke-width="3"/>'+
       '<path d="M12 30L20 6L28 30Z M14 24L25 20 M17 16L23 14" fill="#ffde77" stroke="#c88636" stroke-width="2"/></svg>',50,70,19,12,'ic-charm');
   }
   body+=b.tops.map(({k,x,y})=>layer(topping(k),50+(x-.5)*48,clamp(top+4+y*9,9,79),k<=3||k===11?60:25,k===5||k===6?28:16,'sn-land')).join('');
   return '<div class="ic-dish">'+body+'</div>';
 }
 function draw(s:State){
   const w=s.wish,b=s.drafts[s.station],happy=s.view==='happy',matches=score(b,w);
   if(s.view==='gallery')return plate('parlor-sky')+'<main class="sn-menu"><strong>My treats</strong>'+
     (preview>=0?'<div class="ic-sample">'+dish(s.served[preview].build)+'</div>'+btn('album','All treats'):
     page(s.served.map((v,i)=>btn('peek:'+i,'Look at treat '+(i+1),dish(v.build))),p))+btn('back','Return to counter','↶')+'</main>';
   const wishArt=[pic('base_'+bases[w.base]),w.flavors.map(n=>taste(w.kind,n)).join(''),topping(w.top)];
   const guest=layer(pic('cust_'+customers[w.guest]),81,58,33,45,'ic-guest');
   const ticket='<div class="ic-ticket" aria-label="Wish for '+stations[w.kind]+'">'+wishArt.map((v,i)=>'<div class="'+(matches[i]?'ic-match':'')+'">'+v+'</div>').join('')+'</div>';
   const main='<main class="sn-stage ic">'+plate('parlor-sky')+guest+ticket+
     layer(pic('station_'+stations[b.kind]),24,60,44,44,'ic-station')+'<div class="ic-counter"></div>'+
     '<div class="ic-stand '+(happy?'ic-deliver':'')+'">'+dish(b)+'</div>'+
     (ready(b)&&!happy&&!confirm?btn('serve','Serve this treat',pic('heart_badge'),'sn-float ic-serve',pos(83,84,14,15)):'')+
     (happy?'<div class="ic-stars">'+'★'.repeat(s.served[0].stars)+'</div>':'')+'</main>';
   if(happy)return main+'<aside class="sn-tools"><strong>♥ '+s.hearts+'</strong>'+btn('next','Next customer','➜')+'</aside>';
   const stationRow='<div class="sn-row">'+stations.map((v,i)=>btn('station:'+i,words(v),pic('station_'+v),i===s.station?'sn-on':'')).join('')+'</div>';
   const prompt=ready(b)&&matches.every(Boolean)?'Tap the heart to serve':
     s.view==='tops'?'Choose a topping':b.kind===2&&b.blend===1?'Ready to pour':['Scoop a flavor','Hold to swirl','Fruit, blend, pour','Shave, then decorate'][b.kind];
   const controls='<div class="sn-row">'+(ready(b)?btn('tops','Toppings or tools',s.view==='tops'?pic('tool_dipper'):topping(4)):'')+
      btn('clear','Start this dish over','↶')+(s.served.length?btn('album','My treats','★'):'')+'</div>';
   let cards='',extra='';
   if(s.view==='tops'){
      const list=b.kind===3?[7,8,9,10,11,0,1,2,3,4,5,6]:[0,1,2,3,4,5,6];
      cards=page(list.map(k=>btn('top:'+k,words(tops[k]),topping(k),'sn-touch')),p);
      extra=b.tops.length?btn('untop','Remove last topping','−'):'';
   }else{
     if(b.kind<2)extra='<div class="sn-row">'+bases.slice(0,3).map((k,i)=>btn('base:'+i,k,pic('base_'+k),i===b.base?'sn-on':'')).join('')+'</div>';
     if(b.kind===0)cards=page(flavors.map((k,i)=>btn('scoop:'+i,'Scoop '+k,taste(0,i),'sn-touch')),p);
     if(b.kind===1)cards=page(soft.map((k,i)=>btn('soft:'+i,'Pipe '+k,taste(1,i),'sn-touch')),p);
     if(b.kind===2){
       cards=page(fruit.map((k,i)=>btn('fruit:'+i,'Add '+k,taste(2,i),'sn-touch')),p);
       extra='<div class="sn-row">'+btn('blend','Blend','Blend','sn-touch')+btn('pour','Pour','Pour','sn-touch')+'</div>';
     }
     if(b.kind===3){cards=page(tops.slice(7,11).map((k,i)=>btn('top:'+(i+7),words(k),topping(i+7),'sn-touch')),p);extra=btn('snow','Shave ice','Shave ice','sn-touch');}
   }
   return main+'<aside class="sn-tools">'+(confirm?'<strong>Clear this dish?</strong><div class="sn-row">'+btn('keep','Keep it','↶')+btn('reset','Clear this dish','✓')+'</div>':
      stationRow+'<div class="sn-note" role="status">'+(note||prompt)+'</div>'+cards+extra+controls)+'</aside>';
 }
 return r.start(draw,(key,s,h)=>{
   const [k,arg]=key.split(':'),n=Number(arg),b=s.drafts[s.station];
   note='';let sound='clink',award;
   if(k==='page'){p=n;r.render();return;}
   if(k==='peek'){preview=n;r.render();return;}
   if(k==='clear'||k==='keep'){confirm=k==='clear';r.render();return;}
   if(s.view==='happy'&&k!=='next')return;
   if(k==='menu'||k==='back'){s.view='work';confirm=false;p=0;}
   else if(k==='album'){s.view='gallery';preview=-1;p=0;}
   else if(k==='reset'&&confirm){s.drafts[s.station]=empty(s.station);confirm=false;s.view='work';p=0;}
   else if(k==='station'){s.station=n;s.view='work';p=0;sound='door';}
   else if(k==='base')b.base=n;
   else if(k==='scoop'){
     if(b.scoops.length<4)b.scoops.push({k:n,x:h.drag?clamp((h.x-36)/32,0,1):[.5,.35,.65,.5][b.scoops.length]});
     else note='Four scoops!';sound='scrape';
   }else if(k==='soft'){
     if(b.soft!==n)b.rope=0;b.soft=n;b.rope=Math.min(1,b.rope+Math.max(.34,h.hold/1700));sound='soft';
   }else if(k==='fruit'){
     if(n===5&&b.fruit.length===15&&b.fruit.every(i=>i===5))note='Leave room for fruit';
     else if(!b.fill&&b.fruit.length<16){b.fruit.push(n);b.blend=0;sound='chop';}
     else note='Finish this drink first';
   }else if(k==='blend'){
     if(!b.fruit.some(i=>i!==5))note='Add fruit first';
     else {b.blend=Math.min(1,b.blend+Math.max(.5,h.hold/1200));sound='blend';note=b.blend===1?'Ready to pour':'Blend again';}
   }else if(k==='pour'){
     if(b.blend<1)note='Blend first';
     else {b.fill=Math.min(1,b.fill+Math.max(.5,h.hold/1600));sound='pour';}
   }else if(k==='snow'){b.snow=Math.min(1,b.snow+Math.max(.4,h.hold/1600));sound='scrape';}
   else if(k==='tops'){s.view=s.view==='tops'?'work':'tops';p=0;}
   else if(k==='untop'){b.tops.pop();}
   else if(k==='top'){
     if(!ready(b))note='Shave ice first';
     else if(b.tops.length<48){b.tops.push({k:n,x:h.drag?clamp((h.x-40)/25,0,1):[.5,.23,.77][b.tops.length%3],y:h.drag?clamp((h.y-35)/40,0,1):.3});sound=n===0?'shake':n===1||n===2||n===11?'sauce':'plop';}
     else note='Remove a topping first';
   }else if(k==='serve'&&!confirm&&ready(b)&&!s.served.some(v=>v.id===s.id)){
     const stars=Math.max(1,score(b,s.wish).filter(Boolean).length);
     s.served.unshift({id:s.id,stars,build:structuredClone(b),wish:s.wish});s.hearts+=stars;
     const add=(i:number)=>{if(!s.finds.includes(stickers[i]))s.finds.push(stickers[i]);};
     add(b.kind);if(new Set(b.scoops.map(v=>v.k)).size>=2||b.tops.some(t=>!t.k)||new Set(b.tops.map(t=>t.k)).size>=2)add(4);
     if(stars===3||s.served.length>=3)add(5);
     award={id:s.id,amount:2+stars};s.view='happy';sound='yay';
   }else if(k==='next'&&s.view==='happy'){
     s.id=uid();s.wish=wish(s.wish.guest);s.drafts[s.station]=empty(s.station);s.view='work';p=0;sound='door';
   }else return;
   void r.save(s,sound,award);
 });
}
