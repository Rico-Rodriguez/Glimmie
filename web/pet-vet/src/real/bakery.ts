import type {RealApi} from './api';
import {type Bakery,type Point,type Kind,type Stage,validBakery,fresh,picture,blank,kinds,phases,ingredients,guests,colors,icing,flavors,styles,liners,fillings,shapeCount,candy,trays,wishes,finds,ready,matches,stars,serve,remember,place,topY} from './bakery-model';
import {bowl,oven,svg,icon,jar,treat as drawTreat,topping,filling,layer} from './bakery-art';
import {brush,stir} from './bakery-physics';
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
  const owns=(key:string)=>(api as RealApi & {owns?:(key:string)=>boolean}).owns?.(key)===true;
  const treat=(t:Bakery['t'],small=false,plate=true)=>drawTreat(t,small,plate,owns);
  const initial=api.read();
  const root=document.createElement('section');
  root.className='bk';root.setAttribute('aria-label','Bakery');host.replaceChildren(root);
  if(initial!=null&&!validBakery(initial)){
    root.innerHTML='<div class="bk-dialog" role="alert">Your bakery save needs recovery. Nothing has been replaced.'+btn('home','Home',glyph('home'))+'</div>';
    root.querySelector('button')!.onclick=api.home;
    return ()=>root.remove();
  }
  let s:Bakery=initial??fresh();
  let panelPage=0,trayPage=-1,lastGuest=-1;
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
  function egg(cracked=false){
    return svg('<path d="M17 57C17 36 31 8 50 8S83 36 83 57C83 103 17 103 17 57Z" fill="#fff4d8" stroke="#c98751" stroke-width="4"/>'+(cracked?'<path d="M18 58L40 44 45 64 63 49 82 57" fill="none" stroke="#995937" stroke-width="5"/>':''),'0 0 100 100');
  }
  function kitchen(){
    const t=s.t,o=s.order;
    let work='',tools='',action='',label='',how='',extra='';
    if(s.stage==='mix'){
      work=bowl(s);
      if(s.added.length<5){
        const want=ingredients.find(k=>!s.added.includes(k));
        label='Mixing bowl';how='Add '+want;
        if(s.eggs%2){how='Tap the cracked egg';extra=btn('knock','Knock the parked egg',egg(true),'bk-rest');}
        tools=options(ingredients.filter(k=>!s.added.includes(k)).slice(0,4).map(k=>btn('add:'+k,'Add '+k,icon(k)+ask(k===want)+(s.pours[k]?'<progress max="1" value="'+s.pours[k]+'"></progress>':''))));
      }else{
        const choices=flavors.map((v,i)=>btn('flavor:'+i,'Mix '+v,jar(i)+ask(t.flavor<0&&o.flavor===i)+badge(t.flavor===i)));
        tools=options(choices);
        if(t.flavor<0){label='Mixing bowl';how='Pick a flavor';}
        else {label='Stir the batter';action='stir';how=ready(s)?'Smooth batter':'Stir the bowl';
          if(!ready(s))extra=btn('stir','Stir for me',glyph('stir'),'bk-assist');}
      }
    }else if(s.stage==='bake'){
      work=s.heat===3?treat(t):oven(s,owns('bakery/goldenBungeo'));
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
      const tabStart=trayPage<0?Math.floor(s.tray/3)*3:trayPage;
      tools='<div class="bk-row">'+trays.map((row,i)=>btn('tray:'+i,['Fruit','Candy','Cookies','Party','Sprinkles'][i],icon(topping(row[0]),candy[i])+badge(s.tray===i)+ask(!matches(o,t)[3]&&row.includes(o.top)&&i!==s.tray))).slice(tabStart,tabStart+3).join('')+btn('tabPage','Other types of toppings',glyph(tabStart?'back':'next'))+'</div>'+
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
  function shelf(items:string[]){
    const pages=Math.ceil(items.length/4);panelPage=clamp(panelPage,0,Math.max(0,pages-1));
    return '<div class="bk-shelf">'+items.slice(panelPage*4,panelPage*4+4).join('')+'</div>'+
      (pages>1?'<div class="bk-pages">'+(panelPage?btn('leafBack','Previous shelf',glyph('back')):'')+'<span>'+(panelPage+1)+' / '+pages+'</span>'+
        (panelPage+1<pages?btn('leaf','Next shelf',glyph('next')):'')+'</div>':'');
  }
  function sticker(i:number){
    const star=(x:number,y:number,r:number)=>layer('top_star',[x,y,r,r],'FFDB53');
    const base=['C9B6FF','9CCBFF','9FE3CF','FFE38A','FF8FB8'].map((c,j)=>'<rect x="'+(16+j*5)+'" y="'+(60-11*j)+'" width="'+(68-10*j)+'" height="19" rx="10" fill="#'+c+'" stroke="#985648" stroke-width="2"/>').join('');
    if(i===0)return svg(base+star(67,10,17),'0 0 100 100');
    const t=picture({guest:0,kind:i===3?'bungeoppang':i===2?'cupcake':'cake',color:i===4?0:2,flavor:i,top:i===4?'strawberry':'star'});
    t.crown=i===4;
    if(i===5)return svg(Array.from({length:5},(_,j)=>star(2+j*19,30+Math.abs(2-j)*5,19)).join('')+layer('top_crown',[27,3,46,33],'FFD45B'),'0 0 100 75');
    return treat(t,true,false);
  }
  function panel(){
    let title='',body='';
    if(activePanel==='case'){
      title='My bakery';
      body=s.served.length?shelf(s.served.map((r,i)=>btn('preview:'+i,'Look at '+r.t.kind+' '+(i+1),treat(r.t,true)))):'<div class="bk-empty">'+icon('plate')+'Your bakes will live here</div>';
    }else if(activePanel==='preview'){
      const entry=s.served[preview];
      if(!entry)return '';
      title='My '+entry.t.kind;
      body='<div class="bk-sample">'+treat(entry.t,true)+'</div><div class="bk-row">'+btn('case','Back to the display',glyph('back'))+
        (s.stage==='counter'&&!s.parked?btn('replay','Serve again for fun',icon('bell')):'')+
        btn('remove','Remove this bake',glyph('bin'))+'</div>';
    }else if(activePanel==='finds'){
      title='Bakery stickers';
      body=shelf(finds.map((id,i)=>'<span role="img" aria-label="'+id+(s.finds.includes(id)?' found':' waiting')+'">'+
        (s.finds.includes(id)?sticker(i):icon('plate'))+'</span>'));
    }else if(activePanel==='tint'){
      title='Candy colors';body=shelf([...candy.map((c,i)=>btn('tint:'+i,['Coral','Blush','Rose','Orange','Yellow','Mint','Leaf','Sky','Blue','Lilac','Violet','Cream'][i],icon('top_heart',c)+badge(s.tint===i))),btn('tint:-1','Surprise colors',icon('top_rainbow'))]);
    }else if(activePanel==='move'){
      const d=s.t.drops[selected];if(!d)return '';
      title='Move '+d.name;
      body='<div class="bk-sample">'+treat(s.t,true)+'</div><div class="bk-row">'+btn('prior','Previous decoration',glyph('back'))+
        '<span>'+icon(topping(d.name),candy[d.color])+'</span>'+btn('later','Next decoration',glyph('next'))+'</div>'+
        '<div class="bk-row">'+['left','up','down','right'].map((v,i)=>btn('nudge:'+i,'Move '+v,'<b style="transform:rotate('+[180,270,90,0][i]+'deg)">'+glyph('next')+'</b>')).join('')+'</div><div class="bk-row">'+btn('drop','Remove decoration',glyph('bin'))+'</div>';
    }else if(activePanel==='discard'||activePanel==='clear'||activePanel==='remove'){
      title=activePanel==='discard'?'Start over?':activePanel==='clear'?'Clear toppings?':'Remove this bake?';
      body='<div class="bk-sample">'+treat(activePanel==='remove'?s.served[preview].t:s.t,true)+'</div><div class="bk-row">'+
        btn('close','Keep it',glyph('back')+'Keep')+btn('confirm','Confirm removal',glyph('bin'))+'</div>';
    }
    return '<div class="bk-panel" role="dialog" aria-modal="true" aria-label="'+title+'"><div class="bk-dialog">'+btn('close','Keep and close',glyph('close'),'bk-close')+'<strong>'+title+'</strong>'+body+'</div></div>';
  }
  function alignPage(){
    const index=s.stage==='mix'?(s.t.flavor<0?s.order.flavor:s.t.flavor):
      s.stage==='frost'?(s.t.color<0?s.order.color:s.t.color):
      s.stage==='decorate'?trays[s.tray].indexOf(s.selected):0;
    page=Math.max(0,Math.floor(index/4));
  }
  function render(){
    if(closed)return;
    const focused=root.contains(document.activeElement)?(document.activeElement as HTMLElement)?.dataset.bake:'';
    root.dataset.stage=stage();
    const shopMode=['counter','ready','happy'].includes(stage());
    root.innerHTML='<div class="bk-scene" '+(activePanel?'inert':'')+'><div class="bk-awning"></div>'+header()+(shopMode?shop():kitchen())+'</div>'+
      (activePanel?panel():'')+(fault?'<div class="bk-warning" role="alert">Could not save. Your last bake is safe. '+btn('retry','Try again',glyph('undo'))+'</div>':'');
    const guest=$('.bk-guest');
    if(guest){
      if(lastGuest!==s.order.guest)guest.classList.add('bk-arrival');
      lastGuest=s.order.guest;
      if(tickled)guest.classList.add('bk-tickle');
      if(bite>0&&bite<4)guest.classList.add('bk-chomp');
    }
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
      if(i===3&&!s.replay){
        const a=$('.bk-guest')?.getBoundingClientRect(),b=$('.bk-totals>span')?.getBoundingClientRect();
        if(a&&b)for(let k=0;k<stars(s);k++){
          const heart=document.createElement('div');heart.className='bk-flight';heart.innerHTML=icon('top_heart','EB6470');
          root.append(heart);
          const x=a.left+a.width*.52,y=a.top+a.height*.44;
          const move=(x:number,y:number)=>'translate('+x+'px,'+y+'px)';
          heart.animate([{transform:move(x,y)},{transform:move(x+65+k*28,y*.45)},{transform:move(b.left,b.top)}],
            {duration:1100,delay:k*120,fill:'both',easing:'ease-in-out'}).onfinish=()=>heart.remove();
        }
      }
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
    if(id==='leaf'||id==='leafBack'){panelPage+=id==='leaf'?1:-1;render();return;}
    if(id==='tabPage'){trayPage=(trayPage<0?s.tray>=3:trayPage>0)?0:3;render();return;}
    if(id==='close'){activePanel='';render();return;}
    if(id==='guest'&&st!=='happy'){
      tickled=true;api.sound('magic');render();
      after(810,()=>{tickled=false;render();});return;
    }
    if(['case','finds','remove','clear','discard','move','tint'].includes(id)||key==='preview'){
      if(key==='preview')preview=n;
      else if(!activePanel||id==='tint')panelPage=0;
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
    }else if(id==='resume'&&s.parked){b.parked=false;alignPage();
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
      if(!reduced()){
        busy=true;$('.bk-guest')?.classList.add('bk-leave');
        after(600,()=>{busy=false;if(!closed&&s.stage==='happy')void commit(b,sound);});return;
      }
    }else if(key==='station'&&n>0&&n<phases.indexOf(st)){
      b.stage=phases[n];b.baking=false;page=0;
    }else if(key==='next'&&ready(s)){
      b.stage=phases[phases.indexOf(s.stage)+1];page=0;
      if(b.stage==='decorate')trayPage=-1;
      if(b.stage==='decorate'&&!t.drops.length){b.tray=trays.findIndex(row=>row.includes(o.top));page=Math.floor(trays[b.tray].indexOf(o.top)/4);b.selected=o.top;}
      if(b.stage==='frost'&&b.t.color===-1)page=Math.floor(o.color/4);
      if(b.stage==='ready')sound='magic';
      say(stageNames[phases.indexOf(b.stage)]);
    }else if(st==='mix'){
      if(id==='knock'&&s.eggs%2){
        b.eggs++;b.pours.eggs=b.eggs/4;if(b.eggs===4)b.added.push('eggs');
        if(b.added.length===5)page=Math.floor(o.flavor/4);
        sound='plop';anim='knock';
      }else if(key==='add'&&ingredients.includes(arg)&&!b.added.includes(arg)) {
        if(arg==='eggs'){
          if(dragged&&point){
            const rim=Math.hypot((point.x-300)/266,(point.y-244)/87);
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
        if(dragged&&stroke)stir(b,stroke);else b.mixed=1;
        sound='swish';anim='stirring';
      }else return;
    }else if(st==='bake'){
      if(key==='shape'&&t.shape<0){t.shape=n;sound='plop';}
      else if(key==='pour'&&t.shape>=0&&b.pour<2.4){b.pour=Math.min(2.4,b.pour+(dragged||hold>280?hold/1000:1.45));anim='knock';sound='batter';}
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
        if(dragged&&stroke)brush(t,stroke);else t.spread=true;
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
  let drag:{id:string;pointer:number;x:number;y:number;time:number;lastX:number;lastY:number;distance:number;inside:boolean;dose:number;knocks:number;above:boolean;preview:Bakery;stroke:Point[];moving:number;el:HTMLElement;ghost?:HTMLElement}|null=null;
  let ignoreClick=0;
  function local(x:number,y:number):Point|null{
    const box=$('.bk-work svg')?.getBoundingClientRect();if(!box)return null;
    const unit=s.stage==='mix'?Math.min(box.width,box.height*400/326):Math.min(box.width,box.height);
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
    drag={id,pointer:e.pointerId,x:e.clientX,y:e.clientY,time:performance.now(),lastX:e.clientX,lastY:e.clientY,distance:0,inside:false,dose:0,knocks:0,above:false,preview:structuredClone(s),moving,stroke:p?[p]:[],el};
    el.setPointerCapture(e.pointerId);
  };
  function sampleDrag(d:NonNullable<typeof drag>,e:PointerEvent,p:Point|null){
    const now=performance.now(), delta=Math.hypot(e.clientX-d.lastX,e.clientY-d.lastY);
    d.distance+=delta;
    const inside=d.id==='pour'?panHit(p):!!p&&Math.hypot((p.x-300)/266,(p.y-244)/87)<=1;
    if(d.inside&&inside&&['add:flour','add:sugar','add:milk','pour'].includes(d.id))
      d.dose+=now-d.time+(d.id==='pour'?0:Math.min(20,delta));
    if(d.id==='add:eggs'&&p&&Math.abs(p.x-300)<225){
      const rest=244-66*Math.sqrt(1-((p.x-300)/258)**2)-22;
      if(p.y<rest-6)d.above=true;
      if(p.y>rest+8&&d.above&&d.knocks<2-s.eggs%2){
        d.above=false;d.knocks++;api.sound('plop');
        if(d.ghost)d.ghost.innerHTML=egg(true);
      }
    }
    d.inside=inside;d.lastX=e.clientX;d.lastY=e.clientY;
    if(d.id.startsWith('add:'))d.time=now;
    if(d.id==='pour'){
      if(d.distance>10)d.time=now;
    }
  }
  root.onpointermove=e=>{
    if(!drag||drag.pointer!==e.pointerId)return;
    const p=local(e.clientX,e.clientY);
    sampleDrag(drag,e,p);
    if(p&&drag.stroke.length<1200)drag.stroke.push(p);
    if(drag.distance<8)return;
    const work=$('.bk-work');
    if(drag.id==='stir'&&p&&work){
      stir(drag.preview,drag.stroke.slice(-2),drag.stroke.length>2);
      work.innerHTML=bowl(drag.preview);return;
    }
    if(!drag.ghost){
      const g=document.createElement('div');g.className='bk-ghost';
      g.innerHTML=drag.id==='add:eggs'?egg(!!(s.eggs%2||drag.knocks)):drag.id==='spread'?svg('<path d="M26 92 L47 35 L68 43 L43 98 Q22 106 26 92Z" fill="#'+icing[s.t.color]+'" stroke="#9a6655" stroke-width="3"/><path d="M54 40L68 6" stroke="#ad673c" stroke-width="13" stroke-linecap="round"/>','0 0 100 110'):drag.id==='pipe'?icon('pipingbag',icing[s.t.color]):
        drag.id==='stir'?glyph('stir'):drag.id==='place'?icon(topping(s.t.drops[drag.moving]?.name??s.selected)):
        drag.id==='pour'?bowl(s):drag.el.querySelector('svg')?.outerHTML??'';
      root.append(g);drag.ghost=g;
    }
    drag.ghost.style.left=e.clientX+'px';drag.ghost.style.top=e.clientY+'px';
    if(drag.id==='spread'&&p&&work&&s.t.kind!=='cupcake'){
      const t=structuredClone(s.t);brush(t,drag.stroke);
      work.innerHTML=treat(t);
    }
    if(drag.id.startsWith('add:')&&drag.id!=='add:eggs'&&drag.id!=='add:butter'){
      const tilt=drag.id==='add:milk'?-104:drag.id==='add:sugar'?-112:-118;
      drag.ghost.style.transform='translate(-15%,-128%) rotate('+(drag.inside?tilt:-12)+'deg)';
    }
  };
  const livePour=window.setInterval(()=>{
    if(!drag||closed||document.hidden)return;
    const work=$('.bk-work');if(!work)return;
    const d=drag,ms=performance.now()-d.time;
    if(d.id==='pour'&&(ms>280||d.distance>10)){
      const hit=d.distance<=10||panHit(local(d.lastX,d.lastY));
      const fill=Math.min(2.4,s.pour+(d.distance<=10?ms:d.dose+(hit?ms:0))/1000);
      work.innerHTML=oven({...s,pour:fill},owns('bakery/goldenBungeo'),hit&&fill<2.4);
      const bar=root.querySelector<HTMLProgressElement>('.bk-jug progress');if(bar)bar.value=fill/2.4;
    }else if(d.id==='pipe'&&ms>=800){
      work.innerHTML=treat({...s.t,rings:Math.min(3,s.t.rings+Math.floor(ms/800))});
    }else if(d.id.startsWith('add:')&&d.distance>10){
      const k=d.id.slice(4);if(k==='eggs'||k==='butter')return;
      const fraction=Math.min(1,(s.pours[k]||0)+(d.dose+(d.inside?ms:0))/1200);
      const x=(local(d.lastX,d.lastY)?.x??300)/1.5;
      work.innerHTML=bowl({...s,pours:{...s.pours,[k]:fraction}},d.inside&&fraction<1?k:'',x);
      const bar=d.el.querySelector('progress')??document.createElement('progress');
      bar.max=1;bar.value=fraction;if(!bar.parentNode)d.el.append(bar);
    }
  },75);
  function panHit(p:Point|null){return !!p&&p.x>113&&p.x<487&&p.y>165&&p.y<460;}
  function settle(d:NonNullable<typeof drag>,p:Point|null){
    d.ghost?.remove();
    const moved=d.distance>10;
    ignoreClick=performance.now()+350;
    if(moved&&d.id==='add:eggs'&&d.knocks){
      const b=structuredClone(s);b.eggs+=d.knocks;b.pours.eggs=b.eggs/4;
      if(b.eggs===4)b.added.push('eggs');
      if(b.added.length===5)page=Math.floor(b.order.flavor/4);
      void commit(b,'plop');return;
    }
    if(moved&&d.id==='pour'&&d.dose<1){render();return;}
    const elapsed=d.id.startsWith('add:')||(moved&&d.id==='pour')?d.dose:performance.now()-d.time;
    if(moved&&d.id.startsWith('add:')&&!d.inside&&!d.dose){render();return;}
    if(moved&&!p&&!['stir','spread'].includes(d.id)&&!d.dose){render();return;}
    act(d.id,moved||d.id==='place'?p??undefined:undefined,moved?d.stroke:undefined,moved?d.moving:-1,moved,elapsed);
  }
  const pauseGesture=()=>{
    if(!drag)return;
    const d=drag;drag=null;
    if(d.distance>10&&['spread','stir'].includes(d.id))settle(d,null);
    else if(d.id.startsWith('add:')&&d.distance>10&&!['add:eggs','add:butter'].includes(d.id)){
      if(d.inside)d.dose+=performance.now()-d.time;settle(d,null);
    }else if(d.id==='pour'&&performance.now()-d.time>280){
      if(d.inside)d.dose+=performance.now()-d.time;settle(d,null);
    }
    else {d.ghost?.remove();render();}
  };
  const onVisibility=()=>{if(document.hidden)pauseGesture();};
  document.addEventListener('visibilitychange',onVisibility);
  root.onpointercancel=pauseGesture;
  root.onpointerup=e=>{
    if(!drag||drag.pointer!==e.pointerId)return;
    const d=drag;drag=null;d.ghost?.remove();
    const p=local(e.clientX,e.clientY);
    sampleDrag(d,e,p);settle(d,p);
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
    s=data;activePanel='';alignPage();render();
  });
  alignPage();render();
  return ()=>{closed=true;unsub();timers.forEach(clearTimeout);clearInterval(timer);clearInterval(eye);clearInterval(livePour);document.removeEventListener('visibilitychange',onVisibility);root.remove();live.remove();};
}
