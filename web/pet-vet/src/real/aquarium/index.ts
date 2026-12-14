import type {RealApi} from '../api';
import {room,btn,pos,page,int,uid,uuid,words,clamp} from '../sunlit';
import './style.css';

const species='goldfish clownfish angelfish tetra puffer betta guppy seahorse axolotl seaBunny narwhal'.split(' ');
const forms='galaxyGoldfish blueClownfish goldenAngelfish pinkTetra mintPuffer opalBetta goldenGuppy tealSeahorse starlightAxolotl lavenderSeaBunny pastelNarwhal'.split(' ');
const guests=['crab','octopus','jellyfish','turtle','babyFish'];
const objects='castle chest diver bubbler ship rock seaweed coral anemone grass shell starfish crystal rainbowCoral unicorn koiBridge'.split(' ');
const hidden=['hermitCrab','glowSeahorse','starfish','sunkenPearl'];
const shells=['pinkSpeckle','mintSwirl','lilacStar'];
const tools=['food','wiper','hoop','net','egg','fish','decor','sub'];
type Resident={id:string;k:number;x:number;y:number;rare:boolean;stage:number;bites:number};
type Egg={k:number;x:number;taps:number};
type Deco={k:number;x:number;flip:boolean};
type State={version:1;fish:Resident[];eggs:Egg[];decor:Deco[];finds:string[];night:boolean;pump:boolean;moss:number[];tool:string;pearls:boolean;hatches:number;feeds:number;visitor:number;spots:number[];pearl:boolean;hoop:number;last:number};
const fish=(k:number,x:number,y:number,rare=false,stage=2):Resident=>({id:uid(),k,x,y,rare,stage,bites:0});
const fresh=():State=>({version:1,fish:[0,1,3,3,3,3,3,4].map((k,i)=>fish(k,[24,53,44,55,66,48,59,78][i],[39,30,47,44,50,53,56,39][i])),
  eggs:[{k:8,x:40,taps:0}],decor:[6,3,0,9,11,1,8,7,10].map((k,i)=>({k,x:[12,21,31,46,55,67,79,89,16][i],flip:false})),finds:[],night:false,pump:true,
  moss:[68,52,18,0,25,22,64,48,15,0],tool:'food',pearls:false,hatches:0,feeds:0,visitor:-1,spots:[],pearl:false,hoop:0,last:0});
const range=(x:number)=>Number.isFinite(x)&&x>=0&&x<=100;
export function valid(v:unknown):boolean{
  const s=v as State;
  return !!s&&s.version===1&&tools.includes(s.tool)&&[s.night,s.pump,s.pearls,s.pearl].every(x=>typeof x==='boolean')&&
    [s.hatches,s.feeds,s.hoop,s.last].every(x=>int(x,0,Number.MAX_SAFE_INTEGER))&&int(s.visitor,-1,4)&&
    Array.isArray(s.fish)&&s.fish.length<=24&&s.fish.every(f=>!!f&&uuid(f.id)&&int(f.k,0,10)&&int(f.stage,0,2)&&int(f.bites,0,2)&&typeof f.rare==='boolean'&&range(f.x)&&range(f.y))&&new Set(s.fish.map(f=>f.id)).size===s.fish.length&&
    Array.isArray(s.eggs)&&s.eggs.length<=3&&s.eggs.every(q=>!!q&&int(q.k,8,10)&&int(q.taps,0,2)&&range(q.x))&&
    Array.isArray(s.decor)&&s.decor.length<=20&&s.decor.every(d=>!!d&&int(d.k,0,15)&&range(d.x)&&typeof d.flip==='boolean')&&
    Array.isArray(s.moss)&&s.moss.length===10&&s.moss.every(range)&&Array.isArray(s.spots)&&s.spots.every(x=>int(x,0,3))&&
    Array.isArray(s.finds)&&s.finds.every(x=>[...forms,...guests,'pearl'].includes(x));
}
export async function mount(host:HTMLElement,api:RealApi){
 const r=await room(host,api,'aquarium',fresh,valid),{pic,plate,info}=r;
 const faces=await (await fetch('room/aquarium/faces.json')).json();
 let p=0,msg='',remove='',fed='',panel=false;
 const fishArt=(f:Resident)=>{
   const k=f.rare?'rare/'+forms[f.k]:'fish/'+species[f.k],face=faces[k];
   const details=(face?.eyes||[]).map(([x,y,radius]:number[])=>{
     const [l,t,w,h]=face.ink;
     return '<i class="sn-float" style="'+pos((x-l)*100/w,(y-t)*100/h,radius*175/w,radius*175/h)+'">'+pic('code/eye_'+(fed===f.id?'happy':'open'))+'</i>';
   }).join('');
   return '<div class="aq-body">'+pic(k)+details+(fed===f.id?'<i class="aq-heart">'+pic('code/heart')+'</i>':'')+'</div>';
 };
 const atCapacity=(s:State)=>s.fish.length+s.eggs.length>=24;
 const toolArt=(name:string)=>pic(name==='sub'?'hidden/hermitCrab':'tools/'+name);
 function view(s:State){
   const empty=!s.fish.length,clean=!s.moss.some(Boolean);
   const sea=plate('room-console')+'<div class="aq-reef">'+plate('reef-tank'+(s.night?'-night':''))+'</div>';
   const toys=s.decor.map((d,i)=>{
     const v=objects[d.k],size=info.sizes['decor/'+v],height=clamp(size[1]/8.34,7,26),width=clamp(size[0]/10.24,7,19);
     return btn('decor:'+i,'Move '+words(v),pic('decor/'+v),'sn-float sn-touch aq-object',pos(d.x,81-height/2,width,height)+(d.flip?'scale:-1 1;':''));
   }).join('');
   const fishies=s.fish.map((f,i)=>{
     const [w,h]=info.sizes['fish/'+species[f.k]],scale=[.55,.78,1][f.stage];
     const width=Math.max(7,w*.137*scale),height=Math.max(7,h*.21*scale);
     return btn('swim:'+i,words(species[f.k])+' '+(i+1),fishArt(f),'sn-float sn-touch aq-fish '+(fed===f.id?'aq-fed':''),pos(f.x,f.y,width,height)+'--time:'+(4+i%5)+'s;--phase:-'+(i*1.73)+'s;');
   }).join('');
   const bubbles=s.pump?Array.from({length:7},(_,i)=>'<i class="sn-float aq-bubble" style="'+pos(21+i%2*2,69-i*6,2.3,3)+'--delay:-'+i*.53+'s">'+pic('code/bubble')+'</i>').join(''):'';
   const eggs=s.eggs.map((e,i)=>btn('tap:'+i,'Hatch '+species[e.k]+' '+(e.taps+1)+' of 3',pic('code/egg_'+shells[e.k-8])+'<b>'+('●'.repeat(e.taps))+'</b>','sn-float aq-egg',pos(e.x,74,9,13))).join('');
   const spots=s.tool==='sub'?hidden.map((k,i)=>s.spots.includes(i)?'':btn('find:'+i,'Explore '+words(k),pic('hidden/'+k),'sn-float',pos(15+22*i,60-i%2*19,11,12))).join(''):'';
   const moss=s.moss.map((m,i)=>m?btn('wipe:'+i,'Clean patch '+(i+1),pic('code/mossPatch'),'sn-float sn-touch aq-moss',pos(10+i*8.9,54+(i%3)*5,5+m/17,4+m/17)):'').join('');
   const visitor=s.visitor<0?'':btn('visitor','Meet '+guests[s.visitor],pic('visitors/'+guests[s.visitor]),'sn-float aq-visit',pos(85,27,14,15));
   const cards=s.tool==='fish'?species.slice(0,8).map((k,i)=>btn('new:'+i,'Add '+k,pic('fish/'+k),'sn-touch')):
    s.tool==='decor'?objects.map((k,i)=>i<12||api.owns('aquarium/'+(['crystal','coral','unicorn','koiBridge'][i-12]))?btn('newDecor:'+i,'Add '+k,pic('decor/'+k),'sn-touch'):'').filter(Boolean):
    s.tool==='egg'?shells.map((k,i)=>btn('egg:'+i,'Lay '+species[8+i]+' egg',pic('code/egg_'+k),'sn-touch')):
    s.tool==='net'?[
      ...s.fish.map((f,i)=>btn('net-swim:'+i,'Select '+words(species[f.k])+' '+(i+1),fishArt(f)+'<span>'+(i+1)+'</span>')),
      ...s.decor.map((d,i)=>btn('net-decor:'+i,'Select '+words(objects[d.k])+' '+(i+1),pic('decor/'+objects[d.k])+'<span>'+(i+1)+'</span>'))
    ]:
    s.tool==='food'?[btn('flakes','Flakes',pic('code/flake')+'<span>Flakes</span>',s.pearls?'':'sn-on'),btn('pearls','Pearl pellets',pic('code/pearlPellet')+'<span>Pearls</span>',s.pearls?'sn-on':'')]:[];
   const action=s.tool==='hoop'?empty?'':btn('jump','Jump through the hoop'):
     s.tool==='wiper'?clean?'':btn('clean','Wipe the glass'):
     s.tool==='net'?btn('cancel','Put net away'):
     s.tool==='food'&&!empty?btn('feed','Feed the youngest'):'';
   const hint=clean&&s.tool==='wiper'?'Glass is clean':
     empty&&['food','hoop'].includes(s.tool)?'Hatch an egg or add a fish':
     s.tool==='sub'&&s.spots.length===hidden.length?'All spots explored':words(s.tool)+' · '+s.fish.length+' fish';
   const bar=panel?page(tools.map(k=>btn('tool:'+k,'Use '+words(k),toolArt(k)+'<span>'+words(k)+'</span>')),p):
    '<div class="sn-row">'+btn('tools','Choose tools',toolArt(s.tool))+btn('pump','Bubbles',pic('code/bubble'),s.pump?'sn-on':'')+btn('night','Day or night',s.night?'☀':'☾')+'</div>'+
     (cards.length?page(cards,p):'')+action;
   return '<main class="sn-stage aq"'+(remove?' inert':'')+'>'+sea+
     (!empty&&s.tool==='food'?btn('water','Drop food here',' ','sn-float aq-water',pos(50,50,94,68)):'')+
     toys+bubbles+(s.tool==='wiper'?fishies+moss:moss+fishies)+eggs+spots+visitor+
     (s.pearl?btn('pearl','Collect pearl',pic('code/pearlPellet'),'sn-float',pos(67,61,8,10)):'')+
     (s.tool==='hoop'&&!empty?btn('jump','Leap',pic('tools/hoop'),'sn-float',pos(36,23,19,18)):'')+'</main>'+
    '<aside class="sn-tools"><div class="sn-note" role="status">'+(msg||hint)+'</div>'+
    (remove?'<strong>Return to the reef?</strong><div class="sn-row">'+btn('cancel','Keep','↶')+btn('confirm','Return','✓')+'</div>':bar)+'</aside>';
 }
 const stop=r.start(view,(key,s,h)=>{
   // The net tray also reaches residents or objects hidden behind other sprites.
   const [k,arg]=key.replace(/^net-/,'').split(':'),n=Number(arg);
   msg='';let sound='bloop',award;
   const found=(name:string)=>{if(!s.finds.includes(name))s.finds.push(name);};
   const pay=(amount:number)=>{award={id:uid(),amount};};
   if(k==='page'){p=n;r.render();return;}
   if(k==='menu'||k==='tools'){panel=!panel;p=0;remove='';r.render();return;}
   if(k==='tool'){s.tool=arg;panel=false;p=0;}
   else if(k==='night')s.night=!s.night;
   else if(k==='pump'){s.pump=!s.pump;sound='pump';}
   else if(k==='pearls'||k==='flakes'){s.pearls=k==='pearls';sound='shake';}
   else if(k==='tap'){
     const e=s.eggs[n];
     if(s.fish.length>=24){msg='Tank full';r.render();return;}
     if(++e.taps===3){
       const rare=Math.random()<.2;s.fish.push(fish(e.k,e.x,59,rare,0));s.eggs.splice(n,1);s.hatches++;
       if(rare)found(forms[e.k]);found('babyFish');s.visitor=4;sound='chime';
     }else sound='tink';
   }else if(k==='egg'){
     if(s.eggs.length<3&&!atCapacity(s))s.eggs.push({k:n+8,x:h.drag?clamp(h.x,11,88):[40,54,80].find(x=>s.eggs.every(e=>Math.abs(e.x-x)>8))??30,taps:0});
     else msg=atCapacity(s)?'Use the net to make space':'Hatch an egg first';
   }else if(k==='new'){
     if(!atCapacity(s)){
       const rare=Math.random()<.2;s.fish.push(fish(n,h.drag?clamp(h.x,13,87):20+(s.fish.length*17)%60,h.drag?clamp(h.y,22,58):28+s.fish.length%4*7,rare));
       if(rare)found(forms[n]);sound='splash';
     }else msg='Use the net to make space';
   }else if(k==='newDecor'){
     if(s.decor.length<20)s.decor.push({k:n,x:h.drag?clamp(h.x,9,91):13+(s.decor.length*13)%75,flip:false});
     else msg='Try the net first';
   }else if(k==='cancel'){remove='';s.tool='food';}
   else if(k==='confirm'&&remove){
     const [type,index]=remove.split(':');
     if(type==='swim')s.fish.splice(+index,1);else s.decor.splice(+index,1);
     remove='';p=Math.max(0,Math.min(p,Math.ceil((s.fish.length+s.decor.length)/4)-1));sound='swish';
   }else if((k==='swim'||k==='decor')&&s.tool==='net'){
     remove=k+':'+n;
     msg=words(k==='swim'?species[s.fish[n].k]:objects[s.decor[n].k])+' '+(n+1);
     r.render();return;
   }
   else if(k==='decor'){
     const d=s.decor[n];if(h.drag)d.x=clamp(h.x,8,92);
     else if(d.k===1&&!s.finds.includes('pearl')){s.pearl=true;sound='creak';}
     else d.flip=!d.flip;
   }else if(k==='pearl'&&s.pearl){found('pearl');s.pearl=false;pay(2);sound='chime';}
   else if(k==='wipe'||k==='clean'){
     const before=s.moss.some(Boolean);
     if(k==='clean')s.moss=s.moss.map(m=>Math.max(0,m-35));
     else s.moss[n]=Math.max(0,s.moss[n]-Math.max(45,h.distance));
     sound='squeak';if(before&&!s.moss.some(Boolean)){pay(3);s.visitor=3;sound='chime';}
   }else if(k==='visitor'&&s.visitor>=0){found(guests[s.visitor]);s.visitor=-1;sound='blub';}
   else if(k==='find'&&!s.spots.includes(n)){s.spots.push(n);s.visitor=n;pay(2);sound='tink';}
   else if(k==='jump'&&s.fish.length){
     s.hoop++;fed=s.fish[(s.hoop-1)%s.fish.length].id;
     if(Date.now()-s.last>10000){s.last=Date.now();pay(2);}sound='boing';
   }else if((k==='feed'||k==='swim'||k==='water'&&s.tool==='food')&&s.fish.length){
     const f=k==='swim'?s.fish[n]:s.fish.reduce((a,b)=>a.stage<=b.stage?a:b);
     if(k==='swim'&&h.drag){f.x=clamp(h.x,12,88);f.y=clamp(h.y,25,58);}
     else {
       fed=f.id;s.feeds++;sound='gulp';
       if(f.stage<2&&++f.bites===3){f.stage++;f.bites=0;pay(2);sound='chime';}
       if(s.feeds%5===0){s.visitor=Math.floor(s.feeds/5)%4;s.moss[s.feeds%10]=55;}
       if(k==='water'){f.x=clamp(h.x,13,87);f.y=clamp(h.y,26,59);}
     }
   }else return;
   void r.save(s,sound,award);
 });
 return stop;
}
