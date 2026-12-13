import './vet.css';
import type {RealApi,Award} from './api';
import {asset,base,makeStage,artName,type Point,type Meta} from './vet-art';
import {ailments,complete,finds,finish,firstClinic,matches,next,patients,place,queue,reset,target,tools,
  unlock,work,type Visit,type Clinic,type Spot,type Sticker} from './vet-model';
export {validVet} from './vet-model';

const labels:Record<string,string>={icepack:'ice pack',stethoscope:'stethoscope',pawL:'left paw',pawR:'right paw',
  headL:'left ear',headR:'right ear',lowL:'lower left leg',lowR:'lower right leg',footL:'left foot',footR:'right foot',
  cheekL:'left cheek',cheekR:'right cheek',sideL:'left side',sideR:'right side',wrap:'wrap',cream:'cream'};
const sounds:Record<string,string>={sponge:'scrub',shower:'splash',towel:'swish',swab:'scrub',bandage:'sticker',
  icepack:'brr',wrap:'zip',syrup:'nom',thermometer:'beep',tissue:'sneeze',toothbrush:'scrub',comb:'bugjump',
  cream:'swish',stethoscope:'heartbeat',brush:'swish',tweezers:'pluck',bow:'sticker',treat:'nom',spray:'spray',feather:'giggle'};
const display=(id:string)=>labels[id]??id;
const test=(e:HTMLElement,id:string)=>{e.dataset.testid=id;return e;};
function node(cls:string,text=''){
  const n=document.createElement('div');n.className=cls;n.textContent=text;return n;
}
function image(key:string,cls=''){
  const img=new Image();img.src=asset(key);img.draggable=false;img.alt='';img.className=cls;return img;
}
function btn(id:string,label:string,content:string|HTMLElement,run:()=>void,cls=''){
  const b=document.createElement('button');b.type='button';b.className=cls;b.dataset.testid=id;
  b.setAttribute('aria-label',label);b.append(content);b.onclick=run;return b;
}
function position(el:HTMLElement,p:Point){
  el.style.left=p.x/6+'%';el.style.top=p.y/6.6+'%';
}
function portrait(id:string,happy:boolean,stickers:Sticker[]){
  const n=node('v-portrait');
  n.append(image('patient-'+id+(happy?'-happy':'-sad')));
  for(const s of stickers){
    const img=image('prop-'+s.prop,'v-worn');position(img,s);
    img.style.transform='translate(-50%,-50%) rotate('+s.rotation+'deg)';n.append(img);
  }
  return n;
}

export async function mountVet(host:HTMLElement,api:RealApi){
  const meta:Meta=await (await fetch(base+'metadata.json')).json();
  const room=node('v-clinic');
  const live=node('v-live');live.setAttribute('aria-live','polite');
  const scene=node('v-scene');
  room.append(scene,live);host.replaceChildren(room);
  let clinic:Clinic=api.read()??firstClinic();
  let busy=false,dead=false,stage:Awaited<ReturnType<typeof makeStage>>|undefined;
  let waitingPage=0,version=0;
  let pointer:number|undefined,gestureEnd:(()=>void)|undefined;
  const say=(message:string)=>{live.textContent=message;};
  function center(name:string):Point{const [x,y]=meta.anchors[name];return {x,y};}
  function current(){return clinic.visits[clinic.active!];}
  function setTray(){
    const v=current();
    const s=v.spots.find(s=>next(s));
    clinic.page=s?Math.floor(tools.indexOf(next(s)!.tool)/4):4;
    clinic.picked=null;
  }
  function toolPic(tool:string){
    const owned=tool==='stethoscope'&&api.owns('petvet/heartScope')||tool==='bandage'&&api.owns('petvet/bowBandage');
    return (owned?'owned-':'')+'tool-'+tool;
  }
  function fittedTool(tool:string,scale:number){
    const ghost=image(toolPic(tool),'v-drag');
    const {repo:[x,y,w,h],tip}=meta.items['tool:'+tool];
    const [tx,ty]=tip??[70,70];
    Object.assign(ghost.style,{width:w*scale+'px',height:h*scale+'px',objectFit:'fill',
      translate:(x-tx)*scale+'px '+(y-ty)*scale+'px',transformOrigin:(tx-x)*scale+'px '+(ty-y)*scale+'px'});
    return ghost;
  }

  // Keep assistance concrete: the same native tool follows the same patient-space
  // target as manual treatment. Visual feedback is never the payment boundary.
  function demonstrate(tool:string,p:Point){
    const pad=scene.querySelector<HTMLElement>('.v-frame');
    if(!pad||matchMedia('(prefers-reduced-motion: reduce)').matches)return;
    const scale=pad.clientWidth/600;
    const ghost=fittedTool(tool,scale);
    ghost.style.position='absolute';position(ghost,p);pad.append(ghost);
    const wash=['sponge','swab','toothbrush','towel','tissue','comb','brush','feather','cream'].includes(tool);
    const wrap=tool==='wrap',drink=tool==='treat'||tool==='syrup';
    const frames=wash?['translate(40%,-40%)','translate(-26%,0)','translate(26%,2%)','translate(-26%,0)','translate(26%,2%)','translate(0,0)']:
      wrap?['translate(-34%,0) rotate(-22deg)','translate(30%,-26%) rotate(30deg)','translate(15%,18%) rotate(90deg)','translate(-8%,0)']:
      drink?['translate(50%,15%) scale(1)','translate(0,0) rotate(-14deg) scale(.92)','translate(0,0) rotate(-20deg) scale(.58)']:
      tool==='shower'?['translate(10%,-110%)','translate(-25%,-95%)','translate(22%,-90%)','translate(0,-86%)']:
      ['translate(32%,-20%)','translate(0,0) scale(.93)','translate(0,0) scale(1)','translate(0,0) scale(.96)'];
    const animation=ghost.animate(frames.map(transform=>({transform})),{duration:wash?780:620,easing:'ease-in-out'});
    animation.onfinish=()=>ghost.remove();
  }
  async function save(award?:Award,pose?:string,p:Point={x:300,y:220},propId?:string,tool?:string){
    if(dead||busy)return;
    busy=true;
    const ok=await api.save(clinic,award);
    if(!ok||dead){busy=false;return;}
    await rebuild();
    if(tool)demonstrate(tool,p);
    if(pose)stage?.react(pose,p,propId,tool);
    if(award&&!dead){
      const badge=test(node('v-award','+5 ★'),'vet-award');
      badge.prepend(image('code-heart'));scene.append(badge);
      window.setTimeout(()=>badge.remove(),3200);api.sound('healed');
      say('All better. Five coins earned.');
    }
    busy=false;
  }
  function checkIn(id:string,fresh=false){
    if(busy)return;
    if(fresh&&complete(clinic.visits[id]))reset(clinic,id);
    clinic.active=id;setTray();api.sound('hop');void save();
  }
  function lobby(){
    if(busy)return;
    clinic.active=null;clinic.picked=null;waitingPage=0;
    const first=queue(clinic)[0];
    if(complete(clinic.visits[first]))reset(clinic,first);
    void save();
  }
  function modal(title:string){
    const d=document.createElement('dialog');d.className='real-dialog v-dialog';
    const h=document.createElement('h2');h.textContent=title;d.append(h);
    d.append(btn('vet-close','Close','×',()=>d.close(),'v-close'));
    d.onclose=()=>d.remove();room.append(d);d.showModal();return d;
  }
  function checkup(){
    if(busy||!clinic.active)return;
    const animal=clinic.active;
    const d=modal('New checkup?');
    d.append(node('v-note','Your visit stays in the care book.'));
    d.append(btn('vet-confirm','Keep this visit and begin another','✓',()=>{
      d.close();reset(clinic,animal);setTray();void save(undefined,'wow');
    }));
  }
  function book(){
    const d=modal('Care book');
    const grid=node('v-grid');
    for(const id of finds){
      const item=node('v-find');
      if(clinic.finds.includes(id))item.append(image('find-'+id));
      else item.textContent='☆';
      item.setAttribute('aria-label',id+(clinic.finds.includes(id)?' collected':' not found'));
      item.setAttribute('role','img');grid.append(item);
    }
    d.append(grid);
    const portraits=node('v-grid');
    for(const [animal,stickers] of Object.entries(clinic.cards)){
      const p=portrait(animal,true,stickers);p.setAttribute('role','img');
      p.setAttribute('aria-label',animal+' first care card');portraits.append(p);
    }
    d.append(portraits);
    if(clinic.archive.length){
      d.append(node('v-note','Past checkups'));
      clinic.archive.forEach((a,i)=>{
        const b=btn('past-'+i,'Restore '+a.animal+' visit '+(i+1),portrait(a.animal,complete(a.visit),a.visit.stickers),()=>{
          if(busy)return;
          // Swapping rather than duplicating makes each visit identity unique.
          const now=clinic.visits[a.animal];
          clinic.visits[a.animal]=a.visit;a.visit=now;clinic.active=a.animal;
          d.close();setTray();void save();
        },'v-old');
        b.append(complete(a.visit)?'♥':'↶');d.append(b);
      });
    }
  }
  function header(exam:boolean){
    const bar=node('v-header'),left=node('v-left'),right=node('v-right');
    const coins=node('v-cash','★ ');coins.append(test(node('',String(api.coins())),'vet-coins'));
    left.append(btn('vet-home','Home','⌂',()=>api.home(),'v-house'),
      btn('vet-book','Care book',image('find-firstHeal'),book),coins);
    const audio=btn('vet-sound','Sound',api.muted()?'♫̸':'♫',()=>{
      audio.textContent=api.toggleMute()?'♫̸':'♫';audio.setAttribute('aria-pressed',String(api.muted()));
      api.sound('hop');
    });
    right.append(audio);
    if(exam)right.append(btn('vet-new','New checkup','↻',checkup),btn('vet-back','Waiting room',image('roomProp-poster_paw'),lobby,'v-paws'));
    bar.append(left,right);scene.append(bar);
  }
  function waiting(){
    scene.onclick=null;
    scene.dataset.testid='vet-lobby';scene.className='v-scene v-lobby';delete scene.dataset.animal;
    header(false);
    const order=queue(clinic),offset=waitingPage*4;
    const row=node('v-wait');
    const suggested=order.find(x=>!clinic.cards[x])??order[0];
    const hint=btn('vet-suggest','See '+suggested,portrait(suggested,true,clinic.visits[suggested].stickers),()=>checkIn(suggested),'v-suggest v-pulse');
    hint.append('➜');scene.append(hint);
    for(const [n,id] of order.slice(offset,offset+4).entries()){
      const v=clinic.visits[id];
      const thought=node('v-thought');
      for(const kind of new Set(v.spots.filter(s=>next(s)).map(s=>s.kind)))thought.append(image('prop-'+ailments[kind].icon));
      if(complete(v))thought.append(image('code-heart'));
      const seat=btn('patient-'+id,id+(clinic.cards[id]?', care card collected':''),image('prop-seat','v-chair'),()=>checkIn(id),'v-seat');
      seat.style.setProperty('--delay',(-n*.44)+'s');
      seat.append(portrait(id,complete(v),v.stickers),thought);
      if(clinic.cards[id]){
        const card=node('v-card');card.append(portrait(id,true,clinic.cards[id]));seat.append(card);
      }
      row.append(seat);
    }
    const nav=node('v-pages');
    const turn=(delta:number)=>{waitingPage=(waitingPage+4+delta)%4;void rebuild();};
    nav.append(btn('vet-previous','Previous patients','‹',()=>turn(-1)),node('',[0,1,2,3].map(i=>i===waitingPage?'●':'○').join(' ')),
      btn('vet-more','More patients','›',()=>turn(1)));
    scene.append(row,nav);
  }
  function applySpot(index:number,tool:string,travel=0,seconds=0,assist=true,sweep=false){
    if(busy||dead||!clinic.active)return;
    const v=current(),s=v.spots[index];
    if(!s||!matches(s,tool))return;
    const p=center(tool==='tissue'?'nose':target(s));
    const old=artName(s,index);
    const advanced=work(s,tool,travel,seconds,assist);
    const finished=advanced&&!next(s);
    if(finished){
      if(s.kind==='mud')unlock(clinic,'sparkleBath');
      if(s.kind==='toothache')unlock(clinic,'sweetTooth');
      if(s.kind==='tummy')unlock(clinic,'tummyHero');
      if(['cold','scrape','sprain','thorns'].includes(s.kind))unlock(clinic,'gentleDoctor');
    }
    api.sound(sounds[tool]);
    let award:Award|undefined;
    if(advanced){
      setTray();
      if(complete(v))award=finish(clinic,clinic.active);
    }
    const pose=award?'healed':tool==='syrup'?'yum':finished?'giggle':advanced&&s.kind==='scrape'?'ouch':'wow';
    const released=finished&&['thorns','fleas','leaves'].includes(s.kind)?old:undefined;
    if(sweep&&!award){
      // Keep the element holding the pointer alive. Commit the completed spot
      // before processing further movement and defer tray replacement to lift.
      void api.save(clinic);stage?.refresh();stage?.react(pose,p,released,tool);
      return;
    }
    void save(award,pose,p,released,assist?tool:undefined);
  }
  function pamper(tool:string,p:Point){
    if(busy||dead)return;
    const v=current();
    if(['bandage','bow'].includes(tool)&&v.stickers.length>=12){
      say('All twelve spots are full. Peel a sticker to make room.');
      const d=modal('Stickers are full');d.append(node('v-note','Peel a sticker to make room.'));return;
    }
    if(tool==='treat'){
      const item=meta.items['patient:'+clinic.active];
      p={x:item.mouth[0],y:item.mouth[1]};
    }
    if(tool==='bow'){
      if(Math.hypot(p.x-300,p.y-250)>185){say('Place the bow on the head.');stage?.react('wow',center('forehead'));return;}
      place(v,'bow'+(clinic.bow++%6),Math.max(195,Math.min(405,p.x)),Math.max(157,Math.min(220,p.y)),-9);
      unlock(clinic,'bowStylist');
    }else if(tool==='bandage'){
      const unclean=v.spots.find(s=>{const q=center(s.anchor);return s.kind==='scrape'&&!s.stage&&Math.hypot(q.x-p.x,q.y-p.y)<140.4;});
      if(unclean){guide('swab');return;}
      place(v,'bandage',Math.max(152,Math.min(447,p.x)),Math.max(198,Math.min(570,p.y)),12);
    }
    clinic.picked=null;api.sound(sounds[tool]??'giggle');
    void save(undefined,tool==='treat'?'yum':tool==='feather'?'giggle':'wow',p,tool==='spray'?'bubbles':undefined,tool);
  }
  function guide(tool?:string){
    const s=current().spots.find(s=>next(s));
    const hint=tool??(s?next(s)!.tool:'treat');
    clinic.page=Math.floor(tools.indexOf(hint)/4);clinic.picked=null;say('Try '+display(hint));
    void save();
  }
  function pick(tool:string){
    if(busy)return;
    const v=current();
    if(tool==='syrup'&&!v.spots.some(s=>next(s)?.tool==='syrup')){
      const pre=v.spots.find(s=>(s.kind==='cold'||s.kind==='tummy')&&!s.stage);
      if(pre){guide(next(pre)!.tool);return;}
    }
    if(tool==='bandage'&&!v.spots.some(s=>next(s)?.tool==='bandage')&&v.spots.some(s=>s.kind==='scrape'&&!s.stage)){
      guide('swab');return;
    }
    if(clinic.picked===tool){
      const i=v.spots.findIndex(s=>matches(s,tool));
      if(i>=0)applySpot(i,tool);
      else pamper(tool,{x:300,y:tool==='bow'?173:396});
      return;
    }
    clinic.picked=tool;api.sound('hop');void save();
  }

  function askPeel(i:number){
    if(busy||room.querySelector('dialog[open]'))return;
    const s=current().stickers[i];if(!s)return;
    const d=modal('Remove this sticker?');
    d.append(btn('vet-peel-confirm','Remove '+s.prop,image('prop-'+s.prop),()=>{d.close();peel(i);},'v-remove'));
  }
  function peel(i:number){
    if(busy)return;
    const [s]=current().stickers.splice(i,1);
    if(!s)return;
    current().peeled=s;api.sound('pluck');void save(undefined,'wow',s,s.prop);
  }

  // A drag accumulates native-space distance or actual stationary contact. Settle
  // partial work on lift, cancel or background. Selecting an icon never consumes it.
  function gesture(b:HTMLElement,tool:string,frame:HTMLElement){
    let moved=false;
    b.onpointerdown=e=>{
      if(busy||pointer!==undefined||!e.isPrimary||e.button!==0)return;
      const id=e.pointerId;pointer=id;b.setPointerCapture(id);moved=false;
      const r=frame.getBoundingClientRect();
      const point=(ev:PointerEvent)=>({x:600*(ev.clientX-r.left)/r.width,y:660*(ev.clientY-r.top)/r.height});
      const first=point(e);
      let changed=false,lastFX=0,lastCue=0;
      let pos=first,index=-1,last=performance.now(),closed=false,dirty=false,worked=false,checkpointAt=0;
      const flush=()=>{if(dirty){dirty=false;checkpointAt=performance.now();void api.save(clinic);}};
      const ghost=fittedTool(tool,Math.max(.64,r.width/600));
      const hover=(p:Point)=>{
        let best=-1,min=Infinity;
        current().spots.forEach((s,i)=>{
          if(!matches(s,tool))return;
          const t=center(tool==='tissue'?'nose':target(s));
          const dx=t.x-p.x,dy=t.y-p.y,d=Math.hypot(dx,dy);
          const reaches=tool==='shower'?Math.abs(dx)<115.2&&dy> -54&&dy<220:d<140.4;
          if(reaches&&d<min){best=i;min=d;}
        });
        return best;
      };
      const settle=(cancel=false,finished=false)=>{
        if(closed)return;
        closed=true;clearInterval(timer);pointer=undefined;gestureEnd=undefined;ghost.remove();
        if(tool==='shower')stage?.water();
        b.onpointermove=b.onpointerup=b.onpointercancel=b.onlostpointercapture=null;
        if(!moved||finished)return;
        if(worked)stage?.refresh();
        flush();
        if(changed&&!dead)void rebuild();
        if(!cancel&&!worked&&index<0&&pos.x>60&&pos.x<540&&pos.y>80&&pos.y<650)pamper(tool,pos);
      };
      const sample=(p:Point)=>{
        if(closed||!moved)return;
        const now=performance.now(),i=hover(p);
        const same=i===index;
        if(!same){flush();index=i;}
        const travel=same?Math.min(95,Math.hypot(pos.x-p.x,pos.y-p.y)):0;
        const seconds=same?Math.min(.12,(now-last)/1000):0;
        last=now;pos=p;
        if(tool==='shower')stage?.water(pos);
        stage?.lookAt(pos.x);
        if(index<0)return;
        const s=current().spots[index],step=next(s)!;
        const early=tool==='tissue'&&s.stage<2;
        const delta=early?travel/140:step.rub?travel/step.rub:step.hold?seconds/step.hold:1;
        if(!delta)return;
        const ratio=(early?s.wipe:s.progress)+delta;
        if(ratio>=1){
          // Store only the atomic completed transition and, if appropriate, its payout.
          // Never put a complete-but-unpaid visit into a transient motion checkpoint.
          const at=index;
          const sweep=current().spots.some((other,j)=>j!==index&&matches(other,tool));
          if(!sweep)settle(false,true);
          else{
            changed=true;worked=true;index=-1;dirty=false;
            frame.querySelector('[data-testid="spot-'+at+'"]')?.remove();
          }
          applySpot(at,tool,travel,seconds,false,sweep);
          return;
        }
        work(s,tool,travel,seconds,false);dirty=true;worked=true;
        if(now-lastFX>=60){stage?.refresh();lastFX=now;}
        if(now-lastCue>550&&['sponge','shower','stethoscope','toothbrush','swab','icepack'].includes(tool)){
          api.sound(sounds[tool]);lastCue=now;
        }
        if(now-checkpointAt>=120)flush();
        const marker=frame.querySelector<HTMLElement>('[data-testid="spot-'+index+'"]');
        if(marker)marker.style.setProperty('--progress',ratio*360+'deg');
      };
      const update=(p:Point)=>{
        // Sample long touch events in art space; a diagonal sweep must not skip
        // the nearest leaflet merely because the OS coalesced two moves.
        const start=pos;
        const count=!worked&&index<0?1:Math.min(48,Math.max(1,Math.ceil(Math.hypot(p.x-start.x,p.y-start.y)/16)));
        for(let j=1;j<=count&&!closed;j++)sample({x:start.x+(p.x-start.x)*j/count,y:start.y+(p.y-start.y)*j/count});
      };
      const timer=window.setInterval(()=>update(pos),40);
      gestureEnd=()=>settle(true);
      b.onpointermove=ev=>{
        if(pointer!==ev.pointerId)return;
        if(Math.hypot(ev.clientX-e.clientX,ev.clientY-e.clientY)>8)moved=true;
        if(!moved)return;
        if(!ghost.isConnected)room.append(ghost);
        ghost.style.left=ev.clientX+'px';ghost.style.top=ev.clientY+'px';update(point(ev));
      };
      b.onpointerup=ev=>{if(pointer===ev.pointerId){update(point(ev));settle();}};
      b.onpointercancel=b.onlostpointercapture=()=>settle(true);
    };
    b.onclick=e=>{if(!moved||!e.detail)pick(tool);};
  }
  async function exam(animal:string,token:number){
    stage??=await makeStage(meta,api.owns('petvet/bowBandage'));
    const v=current();
    await stage.show(animal,v);
    if(token!==version||dead)return;
    scene.className='v-scene v-exam';scene.dataset.testid='vet-exam';scene.dataset.animal=animal;
    header(true);
    const hearts=node('v-hearts');
    for(const kind of new Set(v.spots.map(s=>s.kind))){
      const done=!v.spots.some(s=>s.kind===kind&&next(s));
      const h=done?image('code-heart'):node('','♡');
      h.setAttribute('aria-label',kind+(done?' healed':' needs care'));hearts.append(h);
    }
    scene.append(hearts);
    const frame=node('v-frame'),table=image('roomProp-exam_table','v-table');
    frame.append(table,node('v-shadow'),stage.canvas);
    function tapPatient(p:Point,preferred=-1){
      const picked=clinic.picked;
      if(picked){
        let best=-1,dist=Infinity;
        v.spots.forEach((s,i)=>{
          if(!matches(s,picked))return;
          const q=center(picked==='tissue'?'nose':target(s));
          const d=Math.hypot(q.x-p.x,q.y-p.y);
          if(d<dist){best=i;dist=d;}
        });
        if(best>=0)applySpot(best,picked);else pamper(picked,p);
      }else if(preferred>=0)applySpot(preferred,next(v.spots[preferred])!.tool);
      else {api.sound('giggle');stage?.react('giggle',p);}
    }
    const bare=btn('vet-pat','Pat '+animal,'',()=>{},'v-bare');
    bare.onclick=e=>{
      const box=frame.getBoundingClientRect();
      tapPatient(e.detail?{x:(e.clientX-box.left)*600/box.width,y:(e.clientY-box.top)*660/box.height}:
        {x:300,y:clinic.picked==='bow'?190:407});
    };
    frame.append(bare);
    v.stickers.forEach((s,i)=>{
      const peelable=btn('peel-'+i,'Peel '+s.prop,'',()=>askPeel(i),'v-peel');
      position(peelable,s);frame.append(peelable);
      peelable.onpointerdown=e=>{
        peelable.setPointerCapture(e.pointerId);
        peelable.onpointerup=end=>{if(Math.hypot(end.clientX-e.clientX,end.clientY-e.clientY)>18)peel(i);};
      };
    });
    const first=v.spots.findIndex(s=>!!next(s));
    v.spots.forEach((s,i)=>{
      const step=next(s);if(!step)return;
      const p=center(target(s));
      const action=btn('spot-'+i,display(step.tool)+' on '+display(target(s))+' for '+s.kind,'',()=>{
        tapPatient(p,i);
      },'v-target');
      action.dataset.tool=step.tool;action.dataset.anchor=target(s);
      action.style.setProperty('--progress',s.progress*360+'deg');
      if(i===first||clinic.picked&&matches(s,clinic.picked))action.classList.add('v-targeted');
      position(action,p);frame.append(action);
    });
    scene.onclick=e=>{
      if((e.target===scene||e.target===frame)&&clinic.picked&&!busy){clinic.picked=null;void save();}
    };
    scene.append(frame);
    const help=node('v-cue');
    if(first>=0){
      const spot=v.spots[first],step=next(spot)!;
      const assist=btn('vet-help','Treat '+display(target(spot))+' with '+display(step.tool),image(toolPic(step.tool)),()=>applySpot(first,step.tool),'v-aid v-pulse');
      assist.append('➜',image('prop-'+artName(spot,first)));
      help.append(assist);say('Help '+animal+' with '+display(step.tool));
    }else{
      const animalNext=queue(clinic,animal).find(id=>id!==animal)!;
      const go=btn('vet-next','Next patient, '+animalNext,portrait(animalNext,true,clinic.visits[animalNext].stickers),()=>checkIn(animalNext,true),'v-aid v-pulse');
      go.append('➜');help.append(go);
    }
    scene.append(help);
    const change=(delta:number)=>{
      if(busy)return;
      clinic.page=(clinic.page+delta+5)%5;clinic.picked=null;void save();
    };
    const shelf=node('v-tools');
    for(const j of [0,1]){
      const rack=node('v-rack');
      for(const tool of tools.slice(clinic.page*4+2*j,clinic.page*4+2*j+2)){
        const b=btn('tool-'+tool,display(tool),image(toolPic(tool)),()=>pick(tool),'v-tool');
        b.style.backgroundColor=meta.items['tool:'+tool].tint??'#fff4e6';
        b.setAttribute('aria-pressed',String(clinic.picked===tool));
        if(v.spots.some(s=>next(s)?.tool===tool))b.classList.add('v-needed');
        gesture(b,tool,frame);rack.append(b);
      }
      const page=btn(j?'tools-next':'tools-previous',j?'Next tools':'Previous tools',j?'›':'‹',()=>change(j?1:-1),'v-nav');
      rack.append(page);shelf.append(rack);
    }
    scene.append(shelf);
    if(v.peeled&&v.stickers.length<12){
      const undo=btn('vet-undo-peel','Put the sticker back','↶',()=>{
        if(!v.peeled||busy)return;
        v.stickers.push(v.peeled);delete v.peeled;void save();
      },'v-undo');
      undo.append(image('prop-'+v.peeled.prop));scene.append(undo);
    }
  }
  async function rebuild(){
    const token=++version;
    const focused=document.activeElement as HTMLElement|null;
    const previous=focused&&scene.contains(focused)&&focused.matches(':focus-visible')?focused.dataset.testid:null;
    scene.replaceChildren();
    if(clinic.active)await exam(clinic.active,token);
    else waiting();
    if(previous&&token===version){
      const follow=scene.querySelector<HTMLButtonElement>('[data-testid="'+previous+'"]')??scene.querySelector<HTMLButtonElement>('.v-aid,.v-suggest');
      follow?.focus({preventScroll:true});
    }
  }
  const onHidden=()=>{if(document.hidden)gestureEnd?.();};
  document.addEventListener('visibilitychange',onHidden);
  const off=api.onChange(snapshot=>{if(snapshot&&!busy&&!dead&&pointer===undefined){clinic=snapshot;void rebuild();}});
  if(!api.read())await api.save(clinic);
  await rebuild();
  return ()=>{gestureEnd?.();dead=true;version++;off();stage?.destroy();document.removeEventListener('visibilitychange',onHidden);room.remove();};
}
