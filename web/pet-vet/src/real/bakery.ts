import type {RealApi} from './api';
import {type Bakery,type Point,type Kind,type Stage,validBakery,fresh,picture,blank,kinds,phases,ingredients,guests,colors,icing,flavors,styles,liners,fillings,shapeCount,candy,trays,wishes,finds,ready,matches,stars,serve,remember,place,topY} from './bakery-model';
import {bowl,oven,svg,icon,jar,treat,topping,filling,layer} from './bakery-art';
import './bakery.css';
export {validBakery};

const paths:Record<string,string>={
  home:'M4 13L16 3 28 13V29H20V20H12V29H4Z',
  next:'M5 16H27M16 5L27 16 16 27',back:'M27 16H5M16 5L5 16 16 27',
  undo:'M4 13H18Q30 13 27 23Q25 29 14 27M12 4L4 13 12 21',
  sound:'M3 12H9L17 5V27L9 20H3ZM22 10Q28 16 22 22M26 5Q35 16 26 27',
  silent:'M3 12H9L17 5V27L9 20H3ZM22 12L30 20M22 20L30 12',
  close:'M7 7L25 25M25 7L7 25',check:'M4 17L12 25 28 6',
  bin:'M4 7H28M12 7V3H20V7M7 8L9 29H23L25 8M13 13V23M19 13V23',
  gallery:'M3 5H29V27H3ZM3 23L11 15 18 22 23 17 29 24M20 11H21',
  stir:'M5 19C0 12 9 8 16 8S31 11 28 19S9 25 10 17Q12 13 18 15M4 13L5 20 11 18',
  pour:'M4 6L18 3 22 18 8 21ZM20 5L26 7 21 10M24 22Q28 14 30 22T24 22',
  shift:'M2 16H30M16 2V30M2 16L7 11M2 16L7 21M30 16L25 11M30 16L25 21M16 2L11 7M16 2L21 7M16 30L11 25M16 30L21 25'
};
const glyph=(k:string)=>svg('<path d="'+paths[k]+'" fill="none" stroke="currentColor" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"/>','0 0 32 32');
const btn=(id:string,label:string,art:string,cls='')=>'<button type="button" class="'+cls+'" data-bake="'+id+'" aria-label="'+label+'">'+art+'</button>';
const badge=(active:boolean)=>active?'<i class="bk-check">'+glyph('check')+'</i>':'';
const ask=(active:boolean)=>active?'<i class="bk-ask">'+icon('top_heart','D86568')+'</i>':'';
const stageNames=['Counter','Mix','Bake','Frost','Decorate','Ready','Happy'];
const stageArt=['bell','eggs','oven','pipingbag','top_cherry','bell','top_star'];
const paint=(k:string,col:string)=>icon(k,col);
const artPath='room/bakery-real/';
const seats=['Cherry','Blueberry','Honey','Mint','Lilac','Orange','Coral','Ocean','Leaf','Cream'];
const clamp=(n:number,a:number,b:number)=>Math.max(a,Math.min(b,n));

export function mountBakery(host:HTMLElement,api:RealApi) {
  const initial=api.read();
  const root=document.createElement('section');
  root.className='bk';root.setAttribute('aria-label','Bakery');host.replaceChildren(root);
  if(initial!=null&&!validBakery(initial)){
    root.innerHTML='<div class="bk-dialog" role="alert">Your bakery save needs recovery. Nothing has been replaced.'+btn('home','Home',glyph('home'))+'</div>';
    root.querySelector('button')!.onclick=api.home;
    return ()=>root.remove();
  }
  let s:Bakery=initial??fresh();
  let busy=false, closed=false, fault=false, page=0, activePanel='', preview=-1, selected=-1;
  let bite=-1,tickled=false, blink=false, anim='', ovenAt=0, focusKey='';
  let deferred:Bakery|null=null;
  const timers=new Set<number>();
  const after=(ms:number,fn:()=>void)=>{const id=window.setTimeout(()=>{timers.delete(id);if(!closed)fn();},ms);timers.add(id);};
  const live=document.createElement('div');live.className='bk-live';live.setAttribute('role','status');
  host.append(live);
  const say=(msg:string)=>{live.textContent=msg;};
  const stage=()=>s.parked?'counter':s.stage;
  const $=(name:string)=>root.querySelector<HTMLElement>(name);
  const part=(idx:number)=>{
    const o=s.order;
    return [()=>treat(picture({...o,top:'cherry'}),true,false),()=>jar(o.flavor),()=>icon('top_cream',icing[o.color]),()=>icon('top_'+o.top)][idx]();
  };
  const partName=(idx:number)=>[s.order.kind,flavors[s.order.flavor],colors[s.order.color]+' icing',s.order.top][idx];
  function ticket() {
    const matched=matches(s.order,s.t),free=stage()==='counter'&&!s.parked;
    return '<div class="bk-ticket" role="group" aria-label="Order">'+[0,1,2,3].map(i=>{
      const content=part(i)+badge(!free&&matched[i]);
      return free?btn('wish:'+i,'Change wish: '+partName(i),content):
        '<span role="img" aria-label="'+partName(i)+(matched[i]?' matched':'')+'">'+content+'</span>';
    }).join('')+'</div>';
  }
  function pictureChoice(k:Kind){
    const display=picture({kind:k,guest:0,flavor:k==='cake'?1:2,color:k==='cake'?0:2,top:k==='cake'?'strawberry':'cherry'});
    return btn('make:'+k,'Make '+k,treat(display,true)+ask(k===s.order.kind),'bk-recipe');
  }
  function header(){
    const st=stage(),kitchen=!['counter','ready','happy'].includes(st);
    const idx=phases.indexOf(st);
    const target=[0,1,0,2,3][idx];
    const nav=btn('home','Home',glyph('home'))+
      (kitchen?btn('park','Keep this bake and return to the counter',glyph('back')):btn('case','Open my bakery display',glyph('gallery')))+
      (kitchen?'<div class="bk-small-wish" role="img" aria-label="Wish: '+partName(target)+'">'+part(target)+badge(matches(s.order,s.t)[target])+'</div>':'');
    const station=kitchen?'<nav class="bk-stations" aria-label="Baking stations">'+[1,2,3,4].map(i=>{
      const content=icon(stageArt[i]);
      return i<idx?btn('station:'+i,'Return to '+stageNames[i],content):
        '<span role="img" class="'+(i===idx?'bk-now':'')+'" aria-label="'+stageNames[i]+(i===idx?' now':' later')+'">'+content+'</span>';
    }).join('')+'</nav>':'<div class="bk-totals"><span aria-label="'+s.hearts+' hearts">'+icon('heartjar')+s.hearts+'</span><span aria-label="'+api.coins()+' coins">'+icon('top_star','F4C14E')+api.coins()+'</span></div>';
    return '<div class="bk-head">'+nav+station+(!kitchen?btn('finds','Bakery stickers',icon('top_star','F4CF65')):'')+
      btn('mute',api.muted()?'Turn sound on':'Mute',glyph(api.muted()?'silent':'sound'))+'</div>';
  }
  function customerFace(){
    const expression=tickled?'happy_open':bite>0&&bite<4?'chew':bite===0?'happy_open':
      stage()==='happy'?(stars(s)===3?'star':'happy_open'):blink?'blink':'idle';
    return artPath+'cust_'+guests[s.order.guest]+'-face_'+expression+'.webp';
  }
  function shop(){
    const guest=guests[s.order.guest],happy=stage()==='happy',eating=bite>=0&&bite<4;
    return '<div class="bk-shop">'+
      btn('guest',happy?'Invite another customer':'Tickle '+guest,'<img draggable="false" alt="" src="'+artPath+'cust_'+guest+'-base.webp"><img class="bk-face" alt="" draggable="false" src="'+customerFace()+'">','bk-guest')+
      '<div class="bk-wish">'+(happy&&!eating?'<div class="bk-stars" aria-label="'+stars(s)+' stars">'+icon('top_star','F4CF65').repeat(stars(s))+'</div>':
      '<div class="bk-thought" role="img" aria-label="Dreaming of '+s.order.kind+'">'+icon('thought')+treat(picture(s.order),true,false)+'</div>')+ticket()+'</div>'+
      '<div class="bk-counter">'+icon('counter')+'</div><div class="bk-serve">'+
      (eating?'<div class="bk-bites bk-bite'+bite+'">'+treat(s.t,true)+'</div>':
        happy?btn('customer','Next customer',glyph('next'),'bk-yes'):
        stage()==='ready'?'<div class="bk-ready">'+treat(s.t,true)+'</div>'+btn('bell',s.replay?'Ring the bell for a free replay':'Ring the bell and serve',icon('bell'),'bk-bell')+
          btn('edit',s.replay?'Put this replay away':'Decorate some more',glyph('back'),'bk-edit'):
        s.parked?btn('resume','Continue baking',icon(stageArt[phases.indexOf(s.stage)])+glyph('next'),'bk-resume')+btn('discard','Set this bake aside',glyph('bin')):
        kinds.map(pictureChoice).join(''))+'</div></div>';
  }
  function options(items:string[],limit=4) {
    if(items.length<=limit)return '<div class="bk-grid">'+items.join('')+'</div>';
    const n=Math.ceil(items.length/limit);
    page=clamp(page,0,n-1);
    return '<div class="bk-grid">'+items.slice(page*limit,page*limit+limit).join('')+'</div>'+
      '<div class="bk-pages">'+btn('prev','Previous choices',glyph('back'))+
      '<span aria-label="Page '+(page+1)+' of '+n+'">'+Array.from({length:n},(_,i)=>i===page?'●':'○').join(' ')+'</span>'+
      btn('more','More choices',glyph('next'))+'</div>';
  }
  function kitchen(){
    const t=s.t,o=s.order;
    let work='',tools='',action='',label='',how='',extra='';
    if(s.stage==='mix'){
      work=bowl(s);
      if(s.added.length<5){
        const want=ingredients.find(k=>!s.added.includes(k));
        label='Mixing bowl';how='Add '+want;
        tools=options(ingredients.filter(k=>!s.added.includes(k)).slice(0,4).map(k=>btn('add:'+k,'Add '+k,icon(k)+ask(k===want)+(s.pours[k]?'<progress max="1" value="'+s.pours[k]+'"></progress>':''))));
      }else{
        const choices=flavors.map((v,i)=>btn('flavor:'+i,'Mix '+v,jar(i)+ask(t.flavor<0&&o.flavor===i)+badge(t.flavor===i)));
        tools=options(choices);
        if(t.flavor<0){label='Mixing bowl';how='Pick a flavor';}
        else {label='Stir the batter';action='stir';how=ready(s)?'Smooth batter':'Stir the bowl';
          if(!ready(s))extra=btn('stir','Stir for me',glyph('stir'),'bk-assist');}
      }
    }else if(s.stage==='bake'){
      work=s.heat===3?treat(t):oven(s);
      if(t.shape<0) {
        label='Oven';how=t.kind==='cake'?'How many layers?':t.kind==='cupcake'?'Pick a wrapper':'Pick a filling';
        tools=options(Array.from({length:shapeCount(t.kind)},(_,i)=>t.kind==='cake'?
          btn('shape:'+(i+1),(i+1)+' cake layers',treat({...t,shape:i+1},true)):
          t.kind==='cupcake'?btn('shape:'+i,seats[i]+' wrapper',paint('liner',liners[i])):
          btn('shape:'+i,fillings[i]+' filling',filling(i))));
      }else {
        const pouring=s.pour<2.4;
        action=pouring?'pour':s.heat<3?'bake':'';
        label=how=pouring?'Pour the batter':s.heat===3?'Freshly baked':s.baking?'Warm it faster':'Start the oven';
        tools='<div class="bk-jug">'+(action?btn(action,label,pouring?bowl(s):icon('dial'),'bk-push'):'')+
          '<progress max="1" value="'+(pouring?s.pour/2.4:s.heat/3)+'" aria-label="'+label+'"></progress></div>';
      }
    }else if(s.stage==='frost') {
      work=treat(t);
      const pipe=t.kind==='cupcake';
      action=t.color<0?'':pipe?'pipe':'spread';
      label=how=t.color<0?'Pick icing':pipe?'Pipe a swirl':t.kind==='cake'?'Spread the icing':'Glaze the fish';
      const style=pipe?styles.map((v,i)=>btn('style:'+i,v+' piping',icon('frost_'+v+'3',icing[Math.max(2,t.color)])+badge(t.style===i))).join(''):
        t.kind==='cake'?btn('crown',t.crown?'Remove berry crown':'Add berry crown',icon('top_strawberry')+badge(t.crown)):'';
      tools='<div class="bk-row">'+style+'</div>'+options(icing.map((v,i)=>btn('color:'+i,colors[i]+' icing',paint('top_cream',v)+badge(t.color===i)+ask(t.color<0&&o.color===i))));
      if(action&&!ready(s))extra=btn(action,pipe?'Pipe one ring':'Spread for me',icon('pipingbag',icing[t.color]),'bk-assist');
    }else {
      work=treat(t);action='place';label=how='Decorate';
      tools='<div class="bk-row">'+trays.map((row,i)=>btn('tray:'+i,['Fruit','Candy','Cookies','Party','Sprinkles'][i],icon(topping(row[0]),candy[i])+badge(s.tray===i)+ask(!matches(o,t)[3]&&row.includes(o.top)&&i!==s.tray))).join('')+'</div>'+
        options(trays[s.tray].map(k=>btn('top:'+k,'Add '+k,icon(topping(k),candy[Math.max(0,s.tint)])+ask(k===o.top&&!matches(o,t)[3]))));
      extra='<div class="bk-editbar">'+btn('tint','Candy colors',icon('top_rainbow'))+
        (t.drops.length?btn('move','Move or remove a decoration',glyph('shift'))+btn('clear','Clear toppings',glyph('bin')):'')+
        (s.history.length?btn('undo','Undo last change',glyph('undo')):'')+'</div>';
    }
    const target=action?btn(action,label,work,'bk-work'):'<div class="bk-work" role="img" aria-label="'+label+'">'+work+'</div>';
    return '<div class="bk-kitchen"><div class="bk-table">'+icon('counter')+'</div><div class="bk-zone">'+target+extra+
      '<div class="bk-hint" aria-live="polite">'+how+'</div></div><div class="bk-tools">'+tools+'</div></div>'+
      (ready(s)?btn('next',s.stage==='decorate'?'Take to counter':'Next station',glyph('next'),'bk-forward bk-yes'):'');
  }
  function panel(){
    let title='',body='';
    if(activePanel==='case'){
      title='My bakery';
      body=s.served.length?'<div class="bk-shelf">'+s.served.map((r,i)=>btn('preview:'+i,'Look at '+r.t.kind+' '+(i+1),treat(r.t,true))).join('')+'</div>':'<div class="bk-empty">'+icon('plate')+'Your bakes will live here</div>';
    }else if(activePanel==='preview'){
      const entry=s.served[preview];
      if(!entry)return '';
      title='My '+entry.t.kind;
      body='<div class="bk-sample">'+treat(entry.t,true)+'</div><div class="bk-row">'+btn('case','Back to the display',glyph('back'))+
        (s.stage==='counter'&&!s.parked?btn('replay','Serve again for fun',icon('bell')):'')+
        btn('remove','Remove this bake',glyph('bin'))+'</div>';
    }else if(activePanel==='finds'){
      title='Bakery stickers';
      body='<div class="bk-shelf">'+finds.map((id,i)=>'<span role="img" aria-label="'+id+(s.finds.includes(id)?' found':' waiting')+'">'+
        (s.finds.includes(id)?icon(['frost_swirl3','cake_body1','cupcake_top','top_heart','top_strawberry','top_star'][i],candy[i]):icon('plate'))+'</span>').join('')+'</div>';
    }else if(activePanel==='tint'){
      title='Candy colors';body='<div class="bk-shelf">'+candy.map((c,i)=>btn('tint:'+i,['Coral','Blush','Rose','Orange','Yellow','Mint','Leaf','Sky','Blue','Lilac','Violet','Cream'][i],icon('top_heart',c)+badge(s.tint===i))).join('')+btn('tint:-1','Surprise colors',icon('top_rainbow'))+'</div>';
    }else if(activePanel==='move'){
      const d=s.t.drops[selected];if(!d)return '';
      title='Move '+d.name;
      body='<div class="bk-sample">'+treat(s.t,true)+'</div><div class="bk-row">'+btn('prior','Previous decoration',glyph('back'))+
        '<span>'+icon(topping(d.name),candy[d.color])+'</span>'+btn('later','Next decoration',glyph('next'))+'</div>'+
        '<div class="bk-row">'+['left','up','down','right'].map((v,i)=>btn('nudge:'+i,'Move '+v,'<b style="transform:rotate('+[180,270,90,0][i]+'deg)">'+glyph('next')+'</b>')).join('')+btn('drop','Remove decoration',glyph('bin'))+'</div>';
    }else if(activePanel==='discard'||activePanel==='clear'||activePanel==='remove'){
      title=activePanel==='discard'?'Start over?':activePanel==='clear'?'Clear toppings?':'Remove this bake?';
      body='<div class="bk-sample">'+treat(activePanel==='remove'?s.served[preview].t:s.t,true)+'</div><div class="bk-row">'+
        btn('close','Keep it',glyph('back')+'Keep')+btn('confirm','Confirm removal',glyph('bin'))+'</div>';
    }
    return '<div class="bk-panel" role="dialog" aria-modal="true" aria-label="'+title+'"><div class="bk-dialog">'+btn('close','Keep and close',glyph('close'),'bk-close')+'<strong>'+title+'</strong>'+body+'</div></div>';
  }
  function render(){
    if(closed)return;
    const focused=root.contains(document.activeElement)?(document.activeElement as HTMLElement)?.dataset.bake:'';
    root.dataset.stage=stage();
    const shopMode=['counter','ready','happy'].includes(stage());
    root.innerHTML='<div class="bk-scene" '+(activePanel?'inert':'')+'><div class="bk-awning"></div>'+header()+(shopMode?shop():kitchen())+'</div>'+
      (activePanel?panel():'')+(fault?'<div class="bk-warning" role="alert">Could not save. Your last bake is safe. '+btn('retry','Try again',glyph('undo'))+'</div>':'');
    if(anim) {
      const zone=$('.bk-work,.bk-guest');
      if(zone)zone.classList.add('bk-'+anim);
      anim='';
    }
    const key=focusKey||focused;
    const dest=key?root.querySelector<HTMLButtonElement>('[data-bake="'+key+'"]'):null;
    if(dest&&!dest.closest('[inert]'))dest.focus({preventScroll:true});
    else if(activePanel)root.querySelector<HTMLButtonElement>('.bk-dialog button')?.focus({preventScroll:true});
    else if(key)root.querySelector<HTMLButtonElement>('.bk-forward,.bk-tools button,.bk-serve button,.bk-head button')?.focus({preventScroll:true});
    focusKey='';
  }
  const reduced=()=>matchMedia('(prefers-reduced-motion: reduce)').matches;
  function chew(){
    if(reduced()){api.sound('yay');return;}
    bite=0;render();
    [800,1350,1900,2200].forEach((ms,i)=>after(ms,()=>{
      if(s.stage!=='happy'||bite<0)return;
      bite=i+1;api.sound(i===3?'yay':'nom');render();
    }));
  }
  // Never publish a new state or play the reward until the transaction commits.
  async function commit(next:Bakery, sound='tick', reward?:{id:string;amount:number},celebrate=false) {
    if(busy||closed)return;
    busy=true;
    let ok=false;
    try {ok=validBakery(next)&&await api.save(next,reward);}catch {ok=false;}
    busy=false;
    if(closed)return;
    fault=!ok;
    if(ok){
      s=next;
      if(sound)api.sound(sound);
      if(s.baking&&!ovenAt)ovenAt=performance.now();
      if(!s.baking)ovenAt=0;
    }
    if(deferred) {s=deferred;deferred=null;}
    render();
    if(ok&&celebrate)chew();
  }
  function act(id:string,point?:Point,stroke?:Point[],moving=-1,dragged=false,hold=0){
    if(closed)return;
    if(id==='home'){if(!busy)api.home();return;}
    if(id==='mute'){api.toggleMute();render();return;}
    if(busy)return;
    if(id==='retry'){fault=false;render();return;}
    const [key,arg]=id.split(':'),n=Number(arg),st=stage();
    if(key==='more'||key==='prev'){
      const size=st==='decorate'?trays[s.tray].length:st==='bake'?shapeCount(s.t.kind):12;
      const pages=Math.ceil(size/4);page=(page+(key==='more'?1:pages-1))%pages;render();return;
    }
    if(id==='close'){activePanel='';render();return;}
    if(id==='guest'&&st!=='happy'){
      tickled=true;api.sound('magic');render();
      after(810,()=>{tickled=false;render();});return;
    }
    if(['case','finds','remove','clear','discard','move','tint'].includes(id)||key==='preview'){
      if(key==='preview')preview=n;
      if(id==='move')selected=s.t.drops.length-1;
      activePanel=key;render();return;
    }
    if(key==='prior'||key==='later'){
      selected=(selected+s.t.drops.length+(key==='later'?1:-1))%s.t.drops.length;render();return;
    }
    let b=structuredClone(s),t=b.t,sound='tick';
    const o=b.order;
    if(id==='confirm'){
      if(activePanel==='remove'&&b.served[preview]&&!(b.replay&&JSON.stringify(b.served[preview].t)===JSON.stringify(t))){
        b.served.splice(preview,1);activePanel='case';
      }else if(activePanel==='discard'&&b.parked){
        b=fresh(s);b.order=o;b.t=blank(o.kind);activePanel='';
      }else if(activePanel==='clear'&&st==='decorate'){
        remember(b);t.drops=[];activePanel='';
      }else {activePanel='';render();return;}
    }else if(id==='park'&&['mix','bake','frost','decorate'].includes(st)){
      b.parked=true;ovenAt=0;
    }else if(id==='resume'&&s.parked){b.parked=false;page=0;
    }else if(id==='replay'&&s.stage==='counter'&&!s.parked&&b.served[preview]){
      b.replay=true;b.t=structuredClone(b.served[preview].t);b.stage='ready';activePanel='';sound='magic';
    }else if(key==='wish'&&s.stage==='counter'&&!s.parked){
      if(n===0)o.kind=kinds[(kinds.indexOf(o.kind)+1)%3];
      if(n===1)o.flavor=(o.flavor+1)%12;
      if(n===2)o.color=(o.color+1)%12;
      if(n===3)o.top=wishes[(wishes.indexOf(o.top)+1)%wishes.length];
    }else if(key==='make'&&s.stage==='counter'&&!s.parked&&kinds.includes(arg as Kind)){
      b.stage='mix';b.t=blank(arg as Kind);sound='doorbell';page=0;
    }else if(id==='bell'&&st==='ready'){
      const award=serve(b);void commit(b,'doorbell',award,true);return;
    }else if(id==='edit'&&st==='ready'){
      if(b.replay){b.stage='counter';b.replay=false;b.t=blank(o.kind);}
      else b.stage='decorate';
    }else if((id==='customer'||id==='guest')&&st==='happy'&&(bite<0||bite===4)){
      b=fresh(s);bite=-1;sound='doorbell';page=0;
    }else if(key==='station'&&n>0&&n<phases.indexOf(st)){
      b.stage=phases[n];b.baking=false;page=0;
    }else if(key==='next'&&ready(s)){
      b.stage=phases[phases.indexOf(s.stage)+1];page=0;
      if(b.stage==='decorate'&&!t.drops.length){b.tray=trays.findIndex(row=>row.includes(o.top));page=Math.floor(trays[b.tray].indexOf(o.top)/4);b.selected=o.top;}
      if(b.stage==='frost'&&b.t.color===-1)page=Math.floor(o.color/4);
      if(b.stage==='ready')sound='magic';
      say(stageNames[phases.indexOf(b.stage)]);
    }else if(st==='mix'){
      if(key==='add'&&ingredients.includes(arg)&&!b.added.includes(arg)) {
        if(arg==='eggs'){
          if(dragged&&point){
            const rim=Math.hypot((point.x-300)/266,(point.y-276)/124);
            if(rim<.62){say('Knock the egg on the rim');render();return;}
          }
          b.eggs=dragged?Math.min(4,b.eggs+1):4;
          say('Egg '+Math.ceil(b.eggs/2)+(b.eggs%2?' cracked':' added'));
        }
        const fraction=arg==='eggs'?b.eggs/4:!dragged||arg==='butter'?1:Math.min(1,(s.pours[arg]||0)+Math.max(.25,hold/1200));
        b.pours[arg]=fraction;
        if(fraction===1)b.added.push(arg);
        if(b.added.length===5)page=Math.floor(o.flavor/4);
        anim='knock';sound=arg==='milk'?'glug':arg==='flour'||arg==='sugar'?'grains':'plop';
        if(arg!=='eggs')say(arg+(fraction===1?' added':' pouring'));
      }else if(key==='flavor'&&b.added.length===5){
        t.flavor=n;sound='glug';anim='knock';
      }else if(key==='stir'&&t.flavor>=0){
        const distance=stroke?.reduce((sum,p,i)=>i?sum+Math.hypot(p.x-stroke[i-1].x,p.y-stroke[i-1].y):0,0)??0;
        b.mixed=Math.min(1,b.mixed+(dragged?Math.max(.16,distance/800):1));sound='swish';anim='stirring';
      }else return;
    }else if(st==='bake'){
      if(key==='shape'&&t.shape<0){t.shape=n;sound='plop';}
      else if(key==='pour'&&t.shape>=0&&b.pour<2.4){b.pour=Math.min(2.4,b.pour+(hold>280?hold/1000:1.45));anim='knock';sound='batter';}
      else if(key==='bake'&&b.pour===2.4&&b.heat<3){
        if(b.baking)b.heat=Math.min(3,b.heat+.55);
        b.baking=b.heat<3;sound=b.baking?'oven':'magic';anim='knock';
      }else return;
    }else if(st==='frost'){
      if(key==='color'){t.color=n;sound='squeeze';}
      else if(key==='style'&&t.kind==='cupcake')t.style=n;
      else if(key==='crown'&&t.kind==='cake'){t.crown=!t.crown;sound='magic';}
      else if(key==='pipe'&&t.color>=0&&t.kind==='cupcake'){
        t.rings=Math.min(3,t.rings+Math.max(1,Math.floor(hold/800)));sound='squeeze';anim='pipe';
      }else if(key==='spread'&&t.color>=0&&t.kind!=='cupcake') {
        if(stroke&&stroke.length>1){
          const available=1200-t.strokes.reduce((z,row)=>z+row.length,0);
          if(available>1)t.strokes.push(stroke.slice(0,available));
          const samples:Point[]=[];
          const fish=t.kind==='bungeoppang';
          for(let y=topY(t);y<(fish?407:532);y+=20){
            const w=fish?90:y<300?90:y<400?125:165;
            for(let x=300-w;x<=300+w;x+=20)samples.push({x,y});
          }
          const pts=t.strokes.flat();
          if(samples.filter(p=>pts.some(q=>Math.hypot(p.x-q.x,p.y-q.y)<=68)).length/samples.length>.72)t.spread=true;
        }else if(!dragged)t.spread=true;
        sound='smear';anim='knock';
      }else return;
    }else if(st==='decorate'){
      if(key==='tray'){b.tray=n;page=0;}
      else if(key==='tint'){b.tint=n;activePanel='';}
      else if(key==='top'||key==='place'){
        if(moving>=0&&point&&t.drops[moving]){
          remember(b);const d=t.drops[moving];d.x=clamp(point.x,135,465);d.y=clamp(point.y,topY(t)-42,500);
        }else place(b,key==='top'?arg:b.selected,point);
        sound=trays[4].includes(b.selected)?'shake':'plop';anim='knock';
      }else if(id==='undo'&&b.history.length)t.drops=b.history.pop()!;
      else if(key==='nudge'&&t.drops[selected]){
        remember(b);const d=t.drops[selected];d.x=clamp(d.x+[-30,0,30,0][n],135,465);d.y=clamp(d.y+[0,-30,0,30][n],topY(t)-42,500);
      }else if(key==='drop'&&t.drops[selected]){
        remember(b);t.drops.splice(selected,1);activePanel='';
      }else return;
    }else return;
    void commit(b,sound);
  }
  let drag:{id:string;pointer:number;x:number;y:number;time:number;lastX:number;lastY:number;distance:number;inside:boolean;dose:number;stroke:Point[];moving:number;el:HTMLElement;ghost?:HTMLElement}|null=null;
  let ignoreClick=0;
  function local(x:number,y:number):Point|null{
    const box=$('.bk-work svg')?.getBoundingClientRect();if(!box)return null;
    const unit=Math.min(box.width,box.height);
    const a=300+(x-box.left-box.width/2)*600/unit,b=300+(y-box.top-box.height/2)*600/unit;
    return a<0||a>600||b<0||b>600?null:{x:Math.round(a),y:Math.round(b)};
  }
  const button=(e:Event)=>(e.target as Element)?.closest<HTMLElement>('[data-bake]');
  root.onpointerdown=e=>{
    const el=button(e),id=el?.dataset.bake;
    if(!id||!el||busy||drag||!e.isPrimary||!(/^(add:|top:|place$|stir$|spread$|pour$|pipe$)/).test(id))return;
    const p=local(e.clientX,e.clientY);
    let moving=-1;
    if(id==='place'&&p)for(let i=s.t.drops.length-1;i>=0;i--){
      const d=s.t.drops[i];if(Math.hypot(d.x-p.x,d.y-p.y)<43){moving=i;break;}
    }
    drag={id,pointer:e.pointerId,x:e.clientX,y:e.clientY,time:performance.now(),lastX:e.clientX,lastY:e.clientY,distance:0,inside:false,dose:0,moving,stroke:p?[p]:[],el};
    el.setPointerCapture(e.pointerId);
  };
  function sampleDrag(d:NonNullable<typeof drag>,e:PointerEvent,p:Point|null){
    const now=performance.now(), delta=Math.hypot(e.clientX-d.lastX,e.clientY-d.lastY);
    d.distance+=delta;
    const inside=!!p&&Math.hypot((p.x-300)/266,(p.y-276)/124)<=1;
    if(d.inside&&inside)d.dose+=now-d.time+Math.min(20,delta);
    d.inside=inside;d.lastX=e.clientX;d.lastY=e.clientY;
    if(d.id.startsWith('add:'))d.time=now;
  }
  root.onpointermove=e=>{
    if(!drag||drag.pointer!==e.pointerId)return;
    const p=local(e.clientX,e.clientY);
    sampleDrag(drag,e,p);
    if(p&&drag.stroke.length<1200)drag.stroke.push(p);
    if(drag.distance<8)return;
    if(!drag.ghost){
      const g=document.createElement('div');g.className='bk-ghost';
      g.innerHTML=drag.id==='spread'||drag.id==='pipe'?icon('pipingbag',icing[s.t.color]):
        drag.id==='stir'?glyph('stir'):drag.id==='place'?icon(topping(s.t.drops[drag.moving]?.name??s.selected)):
        drag.id==='pour'?bowl(s):drag.el.querySelector('svg')?.outerHTML??'';
      root.append(g);drag.ghost=g;
    }
    drag.ghost.style.left=e.clientX+'px';drag.ghost.style.top=e.clientY+'px';
    if(drag.id==='spread'&&p&&s.t.kind!=='cupcake'){
      const work=$('.bk-work svg');
      if(work){
        const line=document.createElementNS('http://www.w3.org/2000/svg','polyline');
        line.setAttribute('points',drag.stroke.map(v=>v.x+','+v.y).join(' '));line.setAttribute('fill','none');
        line.setAttribute('stroke','#'+icing[s.t.color]);line.setAttribute('stroke-width','43');line.setAttribute('stroke-linecap','round');
        work.querySelector('polyline.bk-paint')?.remove();line.setAttribute('class','bk-paint');work.append(line);
      }
    }
  };
  root.onpointercancel=()=>{drag?.ghost?.remove();drag=null;render();};
  root.onpointerup=e=>{
    if(!drag||drag.pointer!==e.pointerId)return;
    const d=drag;drag=null;d.ghost?.remove();
    const p=local(e.clientX,e.clientY);
    sampleDrag(d,e,p);
    const moved=d.distance>10;
    const elapsed=d.id.startsWith('add:')?d.dose:performance.now()-d.time;
    ignoreClick=performance.now()+350;
    if(moved&&!p){render();return;}
    if(moved&&d.id.startsWith('add:')&&!d.inside){render();return;}
    act(d.id,moved||d.id==='place'?p??undefined:undefined,moved?d.stroke:undefined,moved?d.moving:-1,moved,elapsed);
  };
  root.onclick=e=>{
    const id=button(e)?.dataset.bake;
    if(id&&!(e.detail&&performance.now()<ignoreClick&&/^(add:|top:|place$|stir$|spread$|pour$|pipe$)/.test(id)))act(id);
  };
  root.onkeydown=e=>{
    if(e.key==='Escape'&&activePanel)act('close');
    if(e.key==='Tab'&&activePanel) {
      const buttons=Array.from(root.querySelectorAll<HTMLButtonElement>('.bk-dialog button'));
      const at=buttons.indexOf(document.activeElement as HTMLButtonElement);
      if(at===0&&e.shiftKey){e.preventDefault();buttons.at(-1)?.focus();}
      else if(at===buttons.length-1&&!e.shiftKey){e.preventDefault();buttons[0]?.focus();}
    }
  };
  const timer=window.setInterval(()=>{
    if(closed||busy||document.hidden||!s.baking||s.parked||fault||activePanel){ovenAt=0;return;}
    const now=performance.now();
    if(!ovenAt){ovenAt=now;return;}
    const elapsed=Math.min(450,now-ovenAt);ovenAt=now;
    const b=structuredClone(s);b.heat=Math.min(3,b.heat+elapsed/1000);b.baking=b.heat<3;
    void commit(b,b.baking?'':'magic');
  },250);
  const eye=window.setInterval(()=>{
    if(document.hidden||closed||reduced()||stage()!=='counter'||activePanel)return;
    const el=root.querySelector<HTMLImageElement>('.bk-face');if(!el)return;
    blink=true;el.src=customerFace();
    after(135,()=>{blink=false;el.src=customerFace();});
  },4200);
  const unsub=api.onChange(data=>{
    if(closed||!validBakery(data))return;
    if(busy){deferred=data;return;}
    s=data;activePanel='';page=0;render();
  });
  render();
  return ()=>{closed=true;unsub();timers.forEach(clearTimeout);clearInterval(timer);clearInterval(eye);root.remove();live.remove();};
}
