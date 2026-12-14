import type {RealApi,Award} from '../api';
import {fresh,guests,shapes,sauces,cheeses,toppings,has,find,cut,sectors,rating,type Pizza,type Dab} from './model';
import './pizza.css';
export {valid} from './model';

const polar=(a:number,r=245)=>[Math.cos(a*Math.PI/180)*r,Math.sin(a*Math.PI/180)*r];
const wedge=(a:number,b:number)=>'M0 0L'+polar(a)+'A245 245 0 0 1 '+polar(b)+'Z';
const name=(x:string)=>x.replace(/[A-Z]/g,m=>' '+m.toLowerCase());
const use=(id:string,x:number,y:number,w:number,h=w)=>`<use href="#pz-${id}" x="${x-w/2}" y="${y-h/2}" width="${w}" height="${h}"/>`;
const icon=(id:string)=>`<svg aria-hidden="true" viewBox="0 0 80 80">${use(id,40,40,75)}</svg>`;
const button=(id:string,label:string,body:string,cls='',disabled=false)=>`<button ${disabled?'disabled ':''}class="${cls}" data-pz="${id}" aria-label="${label}" title="${label}">${body}</button>`;
const inks:Record<string,string>={tomato:'#d96554',garlicWhite:'#fff9ef',goguma:'#eba952',mozzarella:'#fff0b7',cornCheese:'#ffd362'};
const toast=(n:number)=>Array.from({length:n},()=>icon('sparkle')).join('');
export async function mount(root:HTMLElement,api:RealApi){
  const el=document.createElement('section');el.className='pz-room';root.replaceChildren(el);
  const [symbols,paths]=await Promise.all([fetch('/room/pizza/symbols.svg').then(r=>r.text()),fetch('/room/pizza/crust.json').then(r=>r.json())]);
  if(!el.isConnected)return ()=>{};
  el.innerHTML=symbols+'<div class="pz-inner"></div>';
  const inner=el.querySelector<HTMLElement>('.pz-inner')!;
  let s:Pizza=api.read()??fresh(),tool='sauce:tomato',tab='sauce',page=0,alive=true,busy=false;
  let pose='',timer=0,tick=0,gesture:{x:number;y:number;id:number;steps:number}|null=null;
  const sound=(id:string)=>api.sound(id);
  function animate(value:string,ms=680){
    pose=value;clearTimeout(timer);timer=window.setTimeout(()=>{pose='';if(alive&&!gesture)draw()},ms);
  }
  async function checkpoint(award?:Award){
    busy=true;
    const ok=await api.save(s,award);
    if(ok&&alive){busy=false;draw();}
    return ok;
  }
  function food(){
    const path=paths[s.shape],brown=s.heat/4;
    const glow=s.heat===4?'#f3a655':'#f9d5a2';
    const crust=`<path d="${path}" fill="${glow}" stroke="#bd7446" stroke-width="7"/>
      <path d="${path}" transform="scale(.91)" fill="${s.heat?'#ffd797':'#fff0cf'}"/>
      <clipPath id="pz-interior"><path d="${path}" transform="scale(.84)"/></clipPath>`;
    const layers=['sauce','cheese','top'].map(kind=>s.dabs.map((d,i)=>{
      if(d.kind!==kind)return '';
      if(kind==='top')return `<g transform="translate(${d.x} ${d.y}) rotate(${i*67%360})">${use(d.item,0,0,d.item==='olive'?32:56)}</g>`;
      if(kind==='sauce')return `<circle cx="${d.x}" cy="${d.y}" r="69" fill="${inks[d.item]}"/>`;
      return Array.from({length:10},(_,j)=>{
        const [x,y]=polar(j*137+i*13,Math.sqrt(j)*18);
        return `<rect transform="translate(${x+d.x} ${y+d.y}) rotate(${j*33})" x="-16" y="-5" width="${33+brown*8}" height="${11+brown*14}" rx="6" fill="${j%3===0?'#fbd576':inks[d.item]}"/>`;
      }).join('');
    }).join('')).join('');
    const cuts=s.cuts.map(a=>`<path transform="rotate(${a})" d="M-232 0H232" stroke="#9a5539" stroke-width="5"/>`).join('');
    const mask=s.served.length?`<clipPath id="pz-left">${sectors(s).map(({start,end},i)=>s.served.includes(i)?'':'<path d="'+wedge(start,end)+'"/>').join('')}</clipPath>`:'';
    return crust&&`${mask}<g ${mask?'clip-path="url(#pz-left)"':''}>${crust}<g clip-path="url(#pz-interior)">${layers}${cuts}</g></g>`;
  }
  function draw(){
    if(!alive)return;
    const active=(document.activeElement as HTMLElement)?.dataset.pz;
    const dough=s.stage==='dough',bake=s.stage==='bake',prep=s.stage==='prep';
    const eating=s.served.length>0,empty=eating&&s.served.length===2*s.cuts.length;
    const person=guests[s.count%guests.length],face=pose==='pull'?'chew':eating?'star':'idle';
    const customer='/room/bakery-real/cust_'+person+'-';
    const plate=dough&&s.roll===0?use('doughBall',0,0,264):food();
    const star=api.owns('pizza/starCutter'),gold=api.owns('pizza/goldOven');
    const overlay=dough&&pose==='roll'?use('rollingPin',0,-22,357,100):pose==='cut'?use(star?'starCutter':'cutter',0,-10,94,238):'';
    const guest=`<div class="pz-guest"><img src="${customer}base.webp" alt="${person}"><img src="${customer}face_${face}.webp" alt=""></div>`;
    const ticket=`<aside class="pz-ticket" aria-label="Order">${s.wants.map(t=>`<span>${icon(t)}<b>${has(s,t)?'✓':s.dabs.filter(d=>d.kind==='top'&&d.item===t).length+'/2'}</b></span>`).join('')}</aside>`;
    const stage=`<svg class="pz-board" viewBox="-255 -255 510 510" role="img" aria-label="Pizza board">
      ${bake?'':'<circle r="249" fill="#c57b4f"/><circle cy="-6" r="243" fill="#f1bd81"/><circle cy="-6" r="225" stroke="#df9e5e" stroke-width="4" fill="#f9d69c"/>'}
      <g class="pz-food ${dough&&pose==='toss'?'pz-toss':''}" transform="scale(${dough&&s.roll?(.54+s.roll*.15):1})">${plate}</g>
      <g class="pz-move">${overlay}</g>
      ${pose==='pull'?'<g class="pz-lift">'+use('firstPizza',0,0,180)+'</g><path class="pz-pull" d="M-20 14Q60 140 178 -138 M10 5Q70 89 198 -136" fill="none" stroke="#ffd779" stroke-width="10"/>':''}
      ${bake?use('steam',-85,-120,88)+use('steam',78,-155,78):''}
    </svg>`;
    const controls=dough?shapes.map(k=>button('shape:'+k,name(k)+' crust',icon(k),s.shape===k?'picked':'')).join(''):
      prep?(tab==='sauce'?sauces:tab==='cheese'?cheeses:toppings.slice(page*3,page*3+3)).map(t=>{
        const image=tab==='sauce'?(t==='tomato'?'tomato':t==='garlicWhite'?'sauceBowl':'goguma'):tab==='cheese'?(t==='cornCheese'?'cornCheeseBowl':'cheesePile'):t;
        return button(tab+':'+t,tab==='sauce'?'Spread '+name(t)+' sauce':tab==='cheese'?'Sprinkle '+name(t):'Add '+name(t),icon(image),tool===tab+':'+t?'picked':'');
      }).join('')+(tab==='top'?button('more','More toppings','›'):''):
      bake?button('stoke','Stoke the fire',icon('flame'),'',s.heat===4)+`<progress aria-label="Baking" max="4" value="${s.heat}"></progress>`:
      (!eating?button('cut','Cut the pizza',icon(star?'starCutter':'cutter'),'',s.cuts.length===6):'')+(!empty&&s.cuts.length?button('serve','Serve a slice',icon('firstPizza')):'')+(eating?button('next','Next customer','↻'):'');
    const tabs=prep?button('tab:sauce','Sauces',icon('sauceBrush'),tab==='sauce'?'picked':'')+button('tab:cheese','Cheeses',icon('cheeseShaker'),tab==='cheese'?'picked':'')+button('tab:top','Toppings',icon('pepperoni'),tab==='top'?'picked':''):'';
    const primary=dough?button('roll','Roll dough',icon('rollingPin'),'go')+button('toss','Toss dough',icon('doughTosser')):
      prep?button('oven','Bake pizza',icon('woodFiredChef'),'go'):
      bake&&s.heat===4?button('pull','Take out pizza',icon('peel'),'go'):eating?`<div class="pz-rating" aria-label="${s.stars} stars">${toast(s.stars)}</div>`:'';
    inner.innerHTML=`<div class="pz-back ${bake?'oven':''}">${bake?'<svg viewBox="0 0 1024 834" preserveAspectRatio="none">'+use('oven',512,417,1024,834)+'</svg>':''}</div>
      ${bake?'<div class="pz-fire '+(gold?'gold':'')+'">'+icon('flame')+icon('flame')+icon('flame')+'</div>':''}
      <nav>${button('home','Home','⌂')}${button('mute','Sound',api.muted()?'♩̸':'♫')}<output data-testid="pizza-coins">★ ${api.coins()}</output>${!eating&&!bake?button('undo','Undo','↶','',dough?s.roll===0:s.stage==='slice'&&!s.cuts.length):''}</nav>
      ${!bake?guest+ticket:''}
      <div class="pz-stage ${bake?'baking':''}">${stage}</div>
      <div class="pz-action">${primary}</div><div class="pz-tabs">${tabs}</div>
      <div class="pz-tray">${controls}</div>`;
    if(active)inner.querySelector<HTMLElement>('[data-pz="'+active+'"]')?.focus({preventScroll:true});
    if(bake&&s.heat<4&&!tick)tick=window.setTimeout(()=>{tick=0;if(!busy&&alive&&s.stage==='bake')void act('stoke');else draw()},870);
  }
  function add(x:number,y:number,kind:Dab['kind'],item:string,continued=false){
    if(s.dabs.length>=300)return;
    const max=s.shape==='round'?154:s.shape==='heart'?100:110;
    const scale=Math.max(1,Math.hypot(x,y)/max);
    const dab:Dab={x:Math.round(x/scale),y:Math.round(y/scale),kind,item};
    if(continued)dab.continued=true;
    s.dabs.push(dab);
  }
  function place(key:string,x?:number,y?:number,continued=false){
    const [kind,item]=key.split(':') as [Dab['kind'],string];
    if(x!==undefined&&y!==undefined)add(x,y,kind,item,continued);
    else if(kind==='top'){const [a,b]=polar(137*s.dabs.length,80+s.dabs.length%4*15);add(a,b,kind,item);}
    else{add(0,0,kind,item);for(let i=0;i<12;i++){const [a,b]=polar(i*30,i%2?123:80);add(a,b,kind,item,true);}}
    sound(kind==='top'?'plop':kind==='sauce'?'spread':'sprinkle');
  }
  async function act(key:string,x?:number,y?:number,angle?:number){
    if(key==='home'){api.home();return;}
    if(key==='mute'){api.toggleMute();draw();return;}
    if(busy||!alive||gesture)return;
    let award:Award|undefined;
    if(key==='undo'){
      if(s.served.length)return;
      if(s.stage==='slice')s.cuts.pop();
      else if(s.dabs.length){
        // A whole brush stroke or assisted spread is one undo, including after reload.
        while(s.dabs.at(-1)?.continued)s.dabs.pop();
        s.dabs.pop();
      }
      else{s.stage='dough';s.roll=Math.max(0,s.roll-1);}
    }else if(s.stage==='dough'){
      if(key.startsWith('shape:')){s.shape=key.split(':')[1];sound('slap');}
      else if(key==='roll'||key==='toss'){
        if(key==='toss'){find(s,'doughTosser');sound('toss');animate('toss');}else{sound('roll');animate('roll');}
        if(++s.roll===3)s.stage='prep';
      }
    }else if(s.stage==='prep'){
      pose='';
      if(key.startsWith('tab:')){tab=key.split(':')[1];tool=tab+':'+(tab==='sauce'?sauces[0]:tab==='cheese'?cheeses[0]:s.wants[0]);page=tab==='top'?Math.floor(toppings.indexOf(s.wants[0])/3):0;draw();return;}
      if(key==='more'){page=(page+1)%4;draw();return;}
      if(key==='oven'){
        if(!s.dabs.length){place('sauce:tomato');}
        s.stage='bake';sound('oven');
      }else{tool=key;place(key,x,y);}
    }else if(s.stage==='bake'){
      if(key==='stoke'&&s.heat<4){s.heat++;sound(s.heat===4?'ding':'fire');if(s.heat===4)find(s,'woodFiredChef');}
      if(key==='pull'&&s.heat===4){s.stage='slice';sound('whoosh');}
    }else if(key==='next'&&s.served.length){pose='';s=fresh(s.count+1,s.finds);tab='sauce';tool='sauce:tomato';page=0;sound('yay');}
    else if(key==='cut'&&!s.served.length){
      if(angle!==undefined)cut(s,angle);else if(!s.cuts.length){cut(s,45);cut(s,135);}else{for(const a of [0,90,30,60,120,150]){const n=s.cuts.length;cut(s,a);if(s.cuts.length>n)break;}}
      animate('cut');sound('crunch');
    }else if(key==='serve'&&s.cuts.length){
      const parts=sectors(s);
      const which=parts.findIndex(({start,end},i)=>{const a=(angle??0)+((angle??0)<parts[0].start?360:0);return !s.served.includes(i)&&(angle===undefined||a>=start&&a<end);});
      if(which<0)return;
      if(!s.served.length){
        s.stars=rating(s);find(s,'firstPizza');if(s.stars===3)find(s,'threeStarPizzaiolo');
        if(s.count>=2||new Set(s.dabs.filter(d=>d.kind==='top').map(d=>d.item)).size>=3)find(s,'masterChef');
        if(s.dabs.some(d=>d.kind==='cheese'))find(s,'cheesePull');
        award={id:s.id,amount:s.stars+2};
      }
      s.served.push(which);animate('pull',1050);
    }
    if(await checkpoint(award)&&key==='serve')sound(s.served.length===s.cuts.length*2?'yay':'stretchy');
  }
  inner.onclick=e=>{const id=(e.target as Element).closest<HTMLElement>('[data-pz]')?.dataset.pz;if(id)void act(id);};
  function point(e:PointerEvent){const r=inner.querySelector('.pz-board')!.getBoundingClientRect();return [(e.clientX-r.left)/r.width*510-255,(e.clientY-r.top)/r.height*510-255];}
  inner.onpointerdown=e=>{
    if(!e.isPrimary||busy||gesture||!(e.target as Element).closest('.pz-board'))return;
    const [x,y]=point(e);gesture={x,y,id:e.pointerId,steps:0};inner.setPointerCapture(e.pointerId);
  };
  inner.onpointermove=e=>{
    if(!gesture||gesture.id!==e.pointerId||s.stage!=='prep')return;
    const [x,y]=point(e);
    if(Math.hypot(x-gesture.x,y-gesture.y)<(tool.startsWith('top')?53:25)||Math.hypot(x,y)>217)return;
    gesture.x=x;gesture.y=y;place(tool,x,y,gesture.steps>0);gesture.steps++;draw();
  };
  function finish(e:PointerEvent){
    if(gesture?.id!==e.pointerId)return;
    const start=gesture;gesture=null;const [x,y]=point(e);
    if(start.steps){void checkpoint();return;}
    if(e.type==='pointercancel')return;
    if(s.stage==='dough')void act(y-start.y< -90?'toss':'roll');
    else if(s.stage==='prep')void act(tool,x,y);
    else if(s.stage==='bake')void act(s.heat===4?'pull':'stoke');
    else if(!s.cuts.length||(!s.served.length&&Math.hypot(x-start.x,y-start.y)>75))void act('cut',x,y,Math.atan2(y-start.y,x-start.x)*180/Math.PI);
    else void act('serve',x,y,(Math.atan2(start.y,start.x)*180/Math.PI+360)%360);
  }
  inner.onpointerup=inner.onpointercancel=finish;
  draw();
  await Promise.all(Array.from(el.querySelectorAll('img'),im=>im.decode().catch(()=>{})));
  el.dataset.testid='pizza-ready';
  return ()=>{alive=false;clearTimeout(timer);clearTimeout(tick);el.remove();};
}
