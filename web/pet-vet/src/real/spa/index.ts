import type {RealApi} from '../api';
import {fresh,start,snapshot,finds,clamp,near,onFace,hint,maskCell,fogCell,masks,tints,trays,categories,label,itemArt,type Point,type Visit,type Toy} from './state';
import {assets,base,painter} from './paint';
import './spa.css';
export {valid} from './state';

export async function mount(root:HTMLElement,api:RealApi){
 const s:Visit=api.read()??start();
 const ask=(str:string)=>root.querySelector<HTMLButtonElement>(str)!;
 const scene=new AbortController(),ev={signal:scene.signal};
 root.innerHTML=`<main class="bubble-spa">
 <header><button data-home aria-label="Home">⌂</button><button data-mute aria-label="Sound"></button>
 <button data-wish aria-label="Show my wish"></button>
 <button data-undo aria-label="Undo last change">↶</button>
 <button data-book aria-label="Saved bath pictures">▣</button>
 <button data-fresh aria-label="Save and refresh bath">⟳</button>
 <span data-testid="spa-coins"></span></header>
 <section class="spa-room"><div class="spa-stage" data-testid="spa-stage">
 <canvas width="1536" height="1050" role="img" aria-label="Bath, toy pool and steamy mirror"></canvas>
 <button data-hit="tap" aria-label="Turn warm tap" style="left:75%;top:35%;width:11%;height:20%"></button>
 <button data-hit="plug" aria-label="Pull or close drain" style="left:78%;top:58%;width:8%;height:10%"></button>
 <button data-hit="nose" aria-label="Tickle nose" style="left:23%;top:46%;width:9%;height:9%"></button>
 <button data-hit="mirror" aria-label="Draw a heart on the mirror" style="left:55%;top:18%;width:15%;height:27%"></button>
 <button data-hit="pool" aria-label="Swish the bath water" style="left:39%;top:68%;width:37%;height:16%"></button>
 <div class="spa-controls"></div></div>
 <nav class="spa-tabs" aria-label="Tool categories"></nav></section>
 <footer><button data-page="-1" aria-label="Previous tools">‹</button><div class="spa-tray"></div>
 <button data-page="1" aria-label="More tools">›</button></footer>
 <aside role="status" aria-live="polite"></aside>
 <dialog aria-label="Bath picture album"></dialog></main>`;
 const page=root.querySelector<HTMLElement>('.bubble-spa')!;
 const cvs=page.querySelector('canvas')!,stage=ask('.spa-stage');
 const kit=await assets(),paint=painter(cvs,kit),fx=paint.fx;
 const sound=(id:string)=>api.sound(id);
 const now=()=>performance.now()/1000;
 const img=(key:string)=>'<img alt="" src="'+base+key+'.webp">';
 const icon=(id:string)=>img(itemArt(id));
 const speak=(msg:string)=>{page.querySelector('aside')!.textContent=msg;};
 const coins=()=>{ask('[data-testid=spa-coins]').textContent='● '+api.coins();};
 const save=(pay=false)=>{void api.save(s,pay?{id:'spa:'+s.receipt,amount:5}:undefined).then(ok=>{
   if(ok&&!scene.signal.aborted){coins();if(pay){paint.burst(362,316,'sparkle',29);sound('chime');speak('Cozy wrap! Five coins saved.');}}
 });};
 const stop=api.onChange(()=>{coins();show();});
 function mark(){s.prior=snapshot(s);}
 function get(id:string){if(!s.finds.includes(id)){s.finds.push(id);speak('Found '+label(id));paint.burst(625,415,'find-'+id,4);}}
 function face(mood:string,seconds=1.2){fx.face=mood;fx.until=now()+seconds;}
 function rows(){return trays[s.tab].filter(item=>(item!=='bomb-yuzu'||api.owns('spa/yuzuBomb'))&&(item!=='toy-goldenDuck'||api.owns('spa/goldenDuck')));}
 function tabFor(id:string){return trays.findIndex(row=>row.includes(id));}
 function show(){
   const old=(document.activeElement as HTMLElement)?.dataset;
   const focused=old?.item||old?.tab||old?.hit;
   const target=hint(s);
   const wantsWater=s.level<39&&s.completed%3===0&&!s.hold;
   const wish=ask('[data-wish]');
   wish.innerHTML=s.hold?'✓  ➜':(wantsWater?img('faucet'):icon(target))+'<span>'+['● ○ ○','● ● ○','● ● ●'][s.completed%3]+'</span>';
   wish.dataset.testid=s.hold?'spa-next':'spa-wish';wish.setAttribute('aria-label',s.hold?'Next wish':wantsWater?'Refill warm bath':'Find '+label(target));
   wish.classList.toggle('pulse',s.hold||wantsWater||tabFor(target)!==s.tab||Math.floor(rows().indexOf(target)/4)!==s.page);
   ask('[data-mute]').textContent=api.muted()?'🔇':'♫';ask('[data-mute]').setAttribute('aria-pressed',String(!api.muted()));
   ask('[data-undo]').disabled=!s.prior;
   ask('.spa-tabs').innerHTML=['bomb-rainbow','tool-sponge','tool-cucumbers','toy-duck'].map((k,i)=>
     '<button aria-label="'+categories[i]+'" aria-pressed="'+(s.tab===i)+'" data-tab="'+i+'">'+img(k)+'</button>').join('');
   const row=rows();if(s.page*4>=row.length)s.page=0;
   ask('.spa-tray').innerHTML=row.slice(s.page*4,s.page*4+4).map(k=>'<button aria-label="'+label(k)+'" data-item="'+k+'" class="'+
     ((!s.hold&&!wantsWater&&matches(k,target)&&k===target)?'pulse':'')+'">'+icon(k)+'</button>').join('');
   for(const b of page.querySelectorAll<HTMLButtonElement>('[data-page]'))b.hidden=row.length<=4;
   const spots=s.toys.map((b,i)=>'<button data-hit="toy'+i+'" aria-label="Play with '+label(b.kind)+'" class="spa-hidden"></button>');
   if(s.bubbles.length)spots.push('<button data-hit="pop" class="spa-hidden" aria-label="Pop a star bubble"></button>');
   if(s.eyes)spots.push('<button data-hit="eyes" class="spa-hidden" aria-label="Remove cucumbers"></button>');
   if(s.cap>=0)spots.push('<button data-hit="cap" class="spa-hidden" aria-label="Change towel color"></button>');
   ask('.spa-controls').innerHTML=spots.join('');
   if(focused)page.querySelector<HTMLButtonElement>('[data-item="'+focused+'"],[data-tab="'+focused+'"],[data-hit="'+focused+'"]')?.focus({preventScroll:true});
   coins();stage.dataset.completed=String(s.completed);stage.dataset.finds=s.finds.join(' ');stage.dataset.mask=String(s.mask.filter(v=>v>=0).length);
 }
 function matches(k:string,target:string){
   if(k===target)return true;
   if(target==='towel'&&k==='sheepTowel')return s.cap>=0;
   return ['bomb-','mask-','sponge-'].some(p=>k.startsWith(p)&&target.startsWith(p));
 }
 function done(k:string){
  let pay=false;
  if(!s.hold&&matches(k,hint(s))&&(s.completed%3!==0||s.level>=39)){
   s.completed++;s.hold=true;pay=s.completed%3===0;
   if(pay)s.keeps.push(snapshot(s));
   else {paint.burst(420,340,'sparkle',13);sound('chime');}
   speak('Wish finished. Choose next wish.');
  }
  save(pay);show();
 }
 function openWish(){
  if(s.hold&&s.completed%3===0){s.receipt=crypto.randomUUID();s.towel=false;s.cap=-1;}
  s.hold=false;const key=hint(s);s.tab=tabFor(key);s.page=Math.floor(rows().indexOf(key)/4);
  if(s.level<39&&s.completed%3===0){s.running=true;s.draining=false;sound('running');}
  save();show();
 }
 function bomb(k:string){
  if(s.level<39){s.waiting=k;sound('plop');speak('Bath bomb waiting for water.');return;}
  s.waiting='';s.color=k;s.soap=Math.min(21,s.soap+3);
  if(k==='rainbow')get('rainbowBath');sound('fizz');face('surprised');paint.splash(568);
  paint.burst(578,624-s.level,'bubble-cluster');paint.burst(582,624-s.level,'sparkle',8);
 }
 function blow(){sound('blow');for(let i=0;i<5&&s.bubbles.length<8;i++){
  const n=s.bubbles.length;s.bubbles.push({x:433+(n%4)*80,y:397-80*Math.floor(n/4)});
 }}
 function pop(i:number){
   if(!s.bubbles[i])return;
   const [p]=s.bubbles.splice(i,1);paint.burst(p.x,p.y,'sparkle',6);sound('pop');
   if(++s.stars>=5){s.stars=0;get('starPopper');bomb('rainbow');}
 }
 function play(b:Toy){
   const whale=b.kind==='whale';b.dy=whale?-146:-225;b.dx=b.kind==='boat'?174:b.dx+28;
   if(whale){get('whaleFountain');paint.burst(b.x,b.y-24,'water',41);}
   sound(whale?'spout':b.kind==='boat'?'toot':b.kind==='turtle'?'squeak2':'squeak');
   if(b.kind==='goldenDuck')paint.burst(b.x,b.y,'sparkle',12);
   face('giggle');paint.splash(b.x);
 }
 function crown(t:number){
  const sets=[[[215,186],[256,158],[300,142],[344,158],[385,186]],[[226,170],[210,126],[202,88],[374,170],[390,126],[398,88]],
   [[222,404],[260,428],[300,438],[340,428],[378,404]]];
  s.foam=sets[s.style].map(([x,y])=>({x:48+.78*x,y:75.4+.78*y,t}));s.style=(s.style+1)%3;
  get('bubbleCrown');sound('scrub');
 }
 function mask(k:number,p?:Point){
   for(let i=0;i<320;i++){const q=maskCell(i);if(onFace(q)&&(!p||near(p,q.x,q.y,33)))s.mask[i]=k;}
   if(k===1&&s.mask.filter(x=>x===1).length>=25)get('strawberryMask');
 }
 function use(k:string,p?:Point,stroke=false){
   const id=k.slice(k.indexOf('-')+1);
   if(k.startsWith('bomb-'))bomb(id);
   else if(k.startsWith('toy-')){
    let b=s.toys.find(t=>t.kind===id);
    if(!b){b={kind:id,x:clamp(p?.x??(460+s.toys.length*96)%370+420,436,780),y:399,dx:0,dy:35};s.toys.push(b);}
    if(p)b.x=clamp(p.x,436,780);play(b);
   }else if(k.startsWith('sponge-')){
    if(!stroke)crown(tints.indexOf(id));else if(s.foam.length>=5)get('bubbleCrown');
    s.cap=-1;s.towel=false;
   }else if(k.startsWith('mask-')){
    if(!stroke)mask(masks.indexOf(id));sound('squish');face('zen');s.towel=false;
   }else if(k==='soap'){s.soap=Math.min(25,s.soap+6);sound('glug');paint.splash(550);}
   else if(k==='wand')blow();
   else if(k==='shower'){
    s.mask.fill(-1);s.foam=[];s.eyes=false;s.towel=false;s.cap=-1;fx.droplets=true;fx.shower=now()+1.35;sound('shower');face('surprised');
   }else if(k==='cucumbers'){s.eyes=!s.eyes;if(s.eyes)get('cucumberZen');sound('plop');}
   else if(k==='mist'){fx.droplets=true;s.fog=true;paint.burst(270,353);sound('drip');}
   else if(k==='towel'||k==='sheepTowel'){
    if(p&&p.x>507&&p.y<332&&k==='towel'){s.fog=false;s.wiped.fill(false);fogTime=0;sound('scrub');save();show();return;}
    if(k==='sheepTowel')s.cap=s.cap<0?0:-1;
    s.towel=k==='towel'||s.cap>=0;fx.droplets=false;
    if(s.towel)get('cozyWrap');sound('squish');face('cozy');
   }
   if((k==='cucumbers'&&!s.eyes)||(k.startsWith('mask-')&&s.mask.filter(v=>v===masks.indexOf(id)).length<25)||(k.startsWith('sponge-')&&s.foam.length<5)){save();show();return;}
   done(k);
 }
 function wipe(p:Point){
   for(let i=0;i<484;i++){const q=fogCell(i);if(near(p,q.x,q.y,19))s.wiped[i]=true;}
 }
 function hit(k:string){
   mark();
   if(k==='tap'){s.draining=false;s.running=!s.running;sound(s.running?'running':'turn');}
   else if(k==='plug'){s.running=false;s.draining=!s.draining;sound(s.draining?'drain':'plug');}
   else if(k==='mirror'){s.fog=true;for(let a=0;a<Math.PI*2;a+=.1)wipe({x:638+52*Math.sin(a)**3,y:217-3*(13*Math.cos(a)-5*Math.cos(2*a)-2*Math.cos(3*a)-Math.cos(4*a))});sound('scrub');}
   else if(k==='pool'){paint.splash(585);s.toys.forEach(t=>t.dx+=80);sound('splash');}
   else if(k==='nose'){face('sneeze',.75);paint.burst(282,363,'bubble-cluster',15);get('sneezeGiggle');sound('bigsplash');}
   else if(k==='eyes'){s.eyes=false;sound('pop');}
   else if(k==='cap'){s.cap=(s.cap+1)%4;sound('turn');}
   else if(k==='pop')pop(0);
   else if(k.startsWith('toy')){const b=s.toys[Number(k.slice(3))];if(b){play(b);done('toy-'+b.kind);return;}}
   save();show();
 }
 function album(){
   const box=page.querySelector('dialog')!;let index=s.keeps.length-1;
   const showPicture=()=>{
    box.innerHTML='<button aria-label="Close pictures" data-close>×</button><canvas width="1536" height="1050"></canvas>'+
      '<nav><button aria-label="Previous picture" data-prev>‹</button><button data-keep aria-label="Add current picture">＋</button>'+
      '<button data-restore aria-label="Reopen picture">↶</button><button aria-label="Next picture" data-after>›</button></nav>';
    const current=s.keeps[index];const display={...s,...structuredClone(current??snapshot(s))};
    painter(box.querySelector('canvas')!,kit).frame(display,1,0);
    ask('[data-close]').onclick=()=>box.close();
    ask('[data-keep]').onclick=()=>{s.keeps.push(snapshot(s));index=s.keeps.length-1;save();showPicture();};
    ask('[data-prev]').disabled=ask('[data-after]').disabled=s.keeps.length<2;
    ask('[data-prev]').onclick=()=>{index=(index+s.keeps.length-1)%s.keeps.length;showPicture();};
    ask('[data-after]').onclick=()=>{index=(index+1)%s.keeps.length;showPicture();};
    ask('[data-restore]').disabled=!current;
    ask('[data-restore]').onclick=()=>{mark();s.keeps.push(snapshot(s));Object.assign(s,structuredClone(current));save();show();box.close();};
   };showPicture();box.showModal();
 }
 page.addEventListener('click',e=>{
   const b=(e.target as HTMLElement).closest('button');if(!b||b.closest('dialog'))return;
   const d=b.dataset;
   if(d.home!==undefined){save();api.home();return;}
   if(d.mute!==undefined){api.toggleMute();show();return;}
   if(d.book!==undefined){album();return;}
   if(d.wish!==undefined){openWish();return;}
   if(d.undo!==undefined&&s.prior){const old=snapshot(s);Object.assign(s,s.prior);s.prior=old;save();show();return;}
   if(d.fresh!==undefined){mark();s.keeps.push(snapshot(s));Object.assign(s,fresh());save();show();return;}
   if(d.tab!==undefined){s.tab=Number(d.tab);s.page=0;save();show();sound('turn');return;}
   if(d.page!==undefined){s.page=1-s.page;save();show();sound('turn');return;}
   if(d.item){if(e.detail&&now()<ignoreUntil)return;mark();use(d.item);return;}
   if(d.hit)hit(d.hit);
 },ev);
 type Drag={kind:string,item:string,p:Point,start:Point,last:Point,index:number,id:number,stroke:boolean,moved:boolean};
 let drag:Drag|null=null,ignoreUntil=0;
 const xy=(e:PointerEvent)=>{const b=cvs.getBoundingClientRect();return {x:clamp((e.clientX-b.left)/b.width*1024,0,1024),y:clamp((e.clientY-b.top)/b.height*700,0,700)};};
 page.addEventListener('pointerdown',e=>{
   if(drag||e.button!==0)return;
   const b=(e.target as HTMLElement).closest('button');
   const item=b?.dataset.item??'';
   if(!item&&e.target!==cvs)return;
   const p=xy(e);let kind='pool',index=-1;
   if(item)kind='item';
   else if((index=s.bubbles.findIndex(b=>near(p,b.x,b.y,41)))>=0)kind='pop';
   else if((index=s.toys.findIndex(b=>near(p,b.x,b.y,51)))>=0)kind='toy';
   else if(p.x>528&&p.x<748&&p.y>108&&p.y<332)kind='mirror';
   else if(p.x>766&&p.y>234&&p.y<392)kind='tap';
   else if(near(p,837,438,46))kind='plug';
   else if(s.eyes&&near(p,282,327,85))kind='eyes';
   else if(s.cap>=0&&near(p,282,217,115))kind='cap';
   else if(near(p,282,358,42))kind='nose';
   else if(p.y<422||p.x<122||p.x>862)return;
   if(!item)cvs.setPointerCapture(e.pointerId);
   drag={kind,item,index,p,start:p,last:p,id:e.pointerId,stroke:false,moved:false};
 },ev);
 page.addEventListener('pointermove',e=>{
   const d=drag;if(!d||e.pointerId!==d.id)return;
   const p=xy(e);if(!d.moved&&near(p,d.start.x,d.start.y,9))return;
   if(!d.moved){mark();d.moved=true;page.setPointerCapture(e.pointerId);}
   d.p=p;
   if(d.item){
    fx.held={id:d.item,p};
    if(near(p,282,312,161)){
     if(d.item.startsWith('mask-')){mask(masks.indexOf(d.item.slice(5)),p);d.stroke=true;}
     if(d.item.startsWith('sponge-')&&!near(p,d.last.x,d.last.y,11)){
      if(s.foam.length<28)s.foam.push({x:clamp(p.x,158,404),y:p.y>345?407:clamp(p.y,143,260),t:tints.indexOf(d.item.slice(7))});
      d.stroke=true;
     }
    }
   }else if(d.kind==='toy'){
    const t=s.toys[d.index];fx.picked=d.index;t.x=clamp(p.x,430,790);t.y=clamp(p.y,276,568);t.dx=clamp((p.x-d.last.x)*6,-225,225);t.dy=0;
   }else if(d.kind==='mirror'){s.fog=true;wipe(p);}
   else if(d.kind==='pool'){
     const dx=p.x-d.last.x;paint.splash(p.x,clamp(dx,-7,7));
     for(const t of s.toys)if(Math.abs(t.x-p.x)<140)t.dx=clamp(t.dx+dx*3,-280,280);
   }
   d.last=p;
 },ev);
 function finish(e:PointerEvent){
   const d=drag;if(!d||d.id!==e.pointerId)return;
   drag=null;fx.held=null;fx.picked=-1;
   if(e.type==='pointercancel'){save();show();return;}
   if(d.kind==='item'){if(d.moved){ignoreUntil=now()+.07;use(d.item,d.p,d.stroke);}return;}
   if(d.kind==='pop'){mark();pop(d.index);save();show();}
   else if(d.moved){save();show();sound(d.kind==='mirror'?'scrub':'slosh');}
   else hit(d.kind==='toy'?'toy'+d.index:d.kind);
 }
 page.addEventListener('pointerup',finish,ev);page.addEventListener('pointercancel',finish,ev);
 let prev=now(),last=prev,fogTime=0,raf=0;
 function tick(){
  const t=now(),dt=Math.min(1/30,t-prev);prev=t;
  if(!document.hidden){
   if(s.running||s.draining){
     const low=s.level<39;
     s.level=clamp(s.level+(s.running?34:-36)*dt,0,156);
     if(s.waiting&&s.level>=39){const k=s.waiting;bomb(k);done('bomb-'+k);}
     if(low!==(s.level<39))show();
     if(s.level===0||s.level===156){s.running=false;s.draining=false;if(!s.level){s.color='';s.soap=0;}save();show();}
   }
   if(!s.fog&&s.level>39&&(fogTime+=dt)>4){s.fog=true;save();}
   if(t-last>.35){last=t;if(s.draining||s.running||drag?.moved)save();}
   paint.frame(s,t,dt);
  }
  raf=requestAnimationFrame(tick);
 }
 const preserve=()=>{if(document.hidden)save();};document.addEventListener('visibilitychange',preserve,ev);
 show();tick();stage.dataset.ready='true';
 return ()=>{cancelAnimationFrame(raf);stop();scene.abort();};
}
