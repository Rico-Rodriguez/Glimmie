import type {RealApi,Award} from '../api';
import {fresh,ingredients,names,recipes,needs,friends,shapes,match,brewColor,type Lab} from './model';
import './lab.css';
export {valid} from './model';

const icon=(k:string)=>`<svg aria-hidden="true" viewBox="0 0 100 100"><use href="#pl-${k}" width="100" height="100"/></svg>`;
const button=(id:string,label:string,body:string,cls='',disabled=false)=>`<button ${disabled?'disabled ':''}aria-label="${label}" title="${label}" data-pl="${id}" class="${cls}">${body}</button>`;
const effects=['heart','bubble','snowflake','moon','cloud','flame','sparkle','sparkle','rainbowArc','rainbowArc','bubble'];
const sounds=['heart','boing','frost','chime','yawn','hiccup','magic','chime','magic','magic','boing'];
export async function mount(root:HTMLElement,api:RealApi){
  const el=document.createElement('section');el.className='pl-lab';root.replaceChildren(el);
  const symbols=await fetch('/room/potion-lab/symbols.svg').then(r=>r.text());
  if(!el.isConnected)return ()=>{};
  el.innerHTML=symbols+'<div class="pl-inner"></div>';
  const inner=el.querySelector<HTMLElement>('.pl-inner')!;
  let s:Lab=api.read()??fresh(),page=0,open=false,busy=false,alive=true,flash='',timer=0;
  let dragSkip='';
  let drag:{id:number;key:string;x:number;y:number;distance:number}|null=null;
  const sound=(id:string)=>api.sound(id);
  const stamp=(id:string)=>{if(!s.finds.includes(id))s.finds.push(id);};
  function burst(name:string){
    flash=name;clearTimeout(timer);timer=window.setTimeout(()=>{flash='';if(alive&&!drag)draw()},900);
  }
  function draw(){
    if(!alive)return;
    const active=(document.activeElement as HTMLElement)?.dataset.pl;
    const rare=match(s),recipe=s.selected<0?s.wish:s.selected;
    const friend=friends[s.friend],color=brewColor(s),effect=s.effect;
    const bottle=s.stand.findIndex(b=>b.recipe===recipe);
    const missing=needs[recipe].find(i=>!s.brews.includes(i));
    const full=s.stand.length>=5,empty=!s.brews.length;
    const hint=bottle>=0?'give:'+bottle:full?'give:0':missing!==undefined?'add:'+missing:recipe===5&&!s.heat?'heat':recipe===3&&!s.night?'night':s.mix<2?'stir':'fill';
    const glow=(id:string)=>hint===id?'pl-glow':'';
    const shelf=s.stand.map((b,i)=>button('give:'+i,'Give '+(recipes[b.recipe]||'custom')+' potion',
      `<span style="--liquid:${b.color}">${icon('bottles-'+(shapes[b.recipe]||'round'))}</span>`,glow('give:'+i))).join('');
    const steps=needs[recipe].map(i=>`<span class="${s.brews.includes(i)?'pl-check':''}">${icon('ingredients-'+ingredients[i])}</span>`).join('');
    const spark=effect<0?'':Array.from({length:5},(_,n)=>`<i style="--i:${n}">${icon('code-'+effects[effect])}</i>`).join('');
    const base='/room/potion-lab/'+friend+'-';
    const cart=ingredients.slice(page*4,page*4+4).map((v,j)=>{
      const i=j+page*4,count=s.brews.filter(n=>n===i).length;
      return button('add:'+i,names[i],icon('ingredients-'+v)+(count?'<b>'+count+'</b>':''),glow('add:'+i),s.brews.length>=40);
    }).join('');
    const catalog=open?`<dialog class="pl-recipes" aria-label="Recipe book">${recipes.map((v,i)=>button('recipe:'+i,v+' recipe',icon('finds-'+v)+(s.finds.includes(v)?'<b>✓</b>':''))).join('')}${button('close','Close recipes','×')}</dialog>`:'';
    inner.className='pl-inner'+(s.night?' pl-night':'');
    inner.innerHTML=`<nav>${button('home','Home','⌂')}${button('mute','Sound',api.muted()?'♩̸':'♫')}<output data-testid="potion-coins">★ ${api.coins()}</output>${button('night','Moonlight',icon(s.night?'code-moon':'code-sparkle'),glow('night'))}</nav>
      <div class="pl-wish">${button('recipes','Recipe book',icon('finds-'+recipes[recipe]))}${steps}${recipe===5?icon('code-flame'):recipe===3?icon('code-moon'):''}</div>
      <div class="pl-table"></div>
      <div class="pl-pal ${[1,6,10].includes(effect)?'pl-float':''}">${icon('tools-cushion')}
        ${button('pet','Play with '+friend,`<img src="${base}${effect===4?'closed':flash==='serve'?'happy':effect>=0?'sparkle':'open'}.webp" alt="">${spark}`,'pl-friend')}
      </div>
      <div class="pl-friends">${button('swap','Change friend','↻')}${button('wish','Friend wish',icon('finds-'+recipes[s.wish]))}</div>
      <div class="pl-vessel ${flash==='stir'?'pl-swirl':''} ${api.owns('potionlab/heartCauldron')?'pl-heart':''}">
        ${icon('tools-tripod')}${icon('cauldron-cauldron')}
        <svg class="pl-juice" viewBox="0 0 280 330" aria-hidden="true">
          <defs><clipPath id="pl-bowl"><path d="M56 15H224V82A128 128 0 1 1 56 82Z"/></clipPath></defs>
          <g clip-path="url(#pl-bowl)"><rect x="0" y="${172-Math.min(88,s.brews.length*15)}" width="280" height="310" fill="${color}"/>
          <ellipse cx="140" cy="${172-Math.min(88,s.brews.length*15)}" rx="144" ry="13" fill="#fff" opacity=".29"/>
          ${Array.from({length:s.heat?19:7},(_,i)=>`<circle cx="${40+i*37%200}" cy="${220+i*23%64}" r="${4+i%7}" fill="none" stroke="white" stroke-width="3" opacity=".69" style="animation-delay:-${i*.3}s"/>`).join('')}
          <path d="M44 185q-8 30 13 62" fill="none" stroke="#fff" opacity=".6" stroke-linecap="round" stroke-width="15"/></g>
        </svg>
        ${button('stir','Stir',icon('tools-paddle'),'pl-paddle '+glow('stir'))}
        ${api.owns('potionlab/fairyLadle')?'<div class="pl-ladle">'+icon('code-sparkle')+'</div>':''}
        ${rare<10?'<div class="pl-result">'+icon('finds-'+recipes[rare])+'</div>':''}
        ${flash==='pour'&&!empty?'<div class="pl-pour">'+icon('ingredients-'+ingredients[s.brews.at(-1)!])+'</div>':''}
      </div>
      <div class="pl-tools">${button('heat',s.heat?'Turn off heat':'Boil',icon(s.heat?'code-flame':'tools-flameDial'),glow('heat'))}
      ${button('mix','Swirl the potion',icon('tools-paddle'),glow('stir'),empty)}
      ${button('undo','Undo last scoop','↶','',empty)}${button('drain','Drain the pot',icon('tools-waterBucket'),'',empty&&!s.heat)}</div>
      <div class="pl-shelf">${icon('tools-tastingStand')}${shelf}</div>
      <div class="pl-fill">${button('fill','Bottle potion',icon('bottles-'+(shapes[rare]||'round')),glow('fill'),full||s.mix<2||empty)}
      ${full?'<span role="status">Give a potion</span>':'<progress max="2" value="'+Math.min(s.mix,2)+'" aria-label="Stirring"></progress>'}</div>
      <div class="pl-tray">${cart}${button('page','Other ingredients',page?'‹':'›',missing!==undefined&&Math.floor(missing/4)!==page?'pl-glow':'')}</div>${catalog}`;
    const dialog=inner.querySelector('dialog');
    if(dialog){
      dialog.oncancel=e=>{e.preventDefault();void act('close');};
      dialog.showModal();
    }else if(active){
      const back=active==='close'||active.startsWith('recipe:')?'recipes':active;
      inner.querySelector<HTMLElement>('[data-pl="'+back+'"]')?.focus({preventScroll:true});
    }
  }
  async function act(key:string){
    if(key==='home'){api.home();return;}
    if(key==='mute'){api.toggleMute();draw();return;}
    if(!alive||busy||drag)return;
    const [what,id]=key.split(':'),i=Number(id);
    let award:Award|undefined,cue='click';
    if(what==='page'){page=1-page;draw();sound('click');return;}
    if(what==='recipes'||what==='close'){open=!open;draw();sound('tink');return;}
    if(what==='recipe'){s.selected=i;open=false;page=Math.floor(needs[i][0]/4);}
    if(what==='wish'){s.selected=-1;page=Math.floor(needs[s.wish][0]/4);}
    if(what==='add'&&s.brews.length<40){s.brews.push(i);s.mix=0;burst('pour');cue='glug';}
    if(what==='undo'){flash='';s.brews.pop();s.mix=0;cue='pop';}
    if(what==='stir'||what==='mix'){s.mix=s.brews.length?Math.min(4,s.mix+2):0;cue='stir';burst('stir');}
    if(what==='heat'){s.heat=!s.heat;cue=s.heat?'boil':'knob';}
    if(what==='night'){s.night=!s.night;cue='chime';}
    if(what==='drain'){flash='';s.brews=[];s.mix=0;s.heat=false;cue='gurgle';}
    if(what==='swap'){s.friend=(s.friend+1)%4;s.effect=-1;cue='boing';}
    if(what==='pet'){s.effect=-1;cue='boing';burst('serve');}
    if(what==='fill'){
      if(!s.brews.length||s.mix<2||s.stand.length>=5){sound('tap');return;}
      const recipe=match(s);
      s.stand.push({id:crypto.randomUUID(),recipe,color:brewColor(s)});
      s.brews=[];s.mix=0;s.heat=false;cue='cork';burst('bottle');
    }
    if(what==='give'){
      const b=s.stand[i];if(!b)return;
      s.effect=b.recipe;cue=sounds[b.recipe];burst('serve');
      if(s.friend===0&&[8,9].includes(b.recipe))stamp('rainbowUnicorn');
      if(s.friend===0&&[1,6,10].includes(b.recipe))stamp('floatingUnicorn');
      if(b.recipe===s.wish){
        s.wish=(s.wish+1)%recipes.length;s.stand.splice(i,1);s.selected=-1;award={id:b.id,amount:3};
      }else if(s.stand.length===5){
        // Return the space when the stand is full; never discard a different bottle.
        s.stand.splice(i,1);
      }
    }
    const result=match(s);
    if(result<10&&!s.finds.includes(recipes[result])){
      stamp(recipes[result]);award={id:crypto.randomUUID(),amount:4};cue='magic';
    }
    busy=true;
    if(await api.save(s,award)&&alive){busy=false;draw();sound(cue);}
  }
  inner.onclick=e=>{const key=(e.target as Element).closest<HTMLElement>('[data-pl]')?.dataset.pl;if(key&&!(e.detail>0&&key===dragSkip))void act(key);dragSkip='';};
  inner.onpointerdown=e=>{
    dragSkip='';const target=e.target as Element;
    const key=target.closest<HTMLElement>('[data-pl]')?.dataset.pl??'';
    if(!e.isPrimary||busy||drag||target.closest('button:disabled')||!(target.closest('.pl-vessel')||key.startsWith('add:')||key.startsWith('give:')))return;
    drag={id:e.pointerId,key:key||'stir',x:e.clientX,y:e.clientY,distance:0};
    (target.closest('button')??inner).setPointerCapture(e.pointerId);
  };
  inner.onpointermove=e=>{
    if(!drag||drag.id!==e.pointerId)return;
    drag.distance+=Math.hypot(drag.x-e.clientX,drag.y-e.clientY);drag.x=e.clientX;drag.y=e.clientY;
    if(drag.key==='stir')inner.querySelector<HTMLElement>('.pl-paddle svg')!.style.transform='rotate('+Math.sin(drag.distance/42)*35+'deg)';
  };
  inner.onpointerup=e=>{
    if(drag?.id!==e.pointerId)return;
    const {key,distance}=drag;drag=null;
    if(distance>16||!(e.target as Element).closest('button')){
      e.preventDefault();dragSkip=key;
      if(distance>16&&key!=='stir'){
        const hit=document.elementFromPoint(e.clientX,e.clientY);
        if(key.startsWith('give:')&&!hit?.closest('.pl-pal'))return;
        if(key.startsWith('add:')&&!hit?.closest('.pl-vessel'))return;
      }
      void act(key);
    }
  };
  inner.onpointercancel=()=>{drag=null;};
  draw();
  await Promise.all(Array.from(el.querySelectorAll('img'),i=>i.decode().catch(()=>{})));
  el.dataset.testid='potion-lab-ready';
  return ()=>{alive=false;clearTimeout(timer);el.remove();};
}
