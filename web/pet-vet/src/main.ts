import { catalog,games,itemKey,steps,type Activity,type Art,type Choice,type Game } from './catalog';
import { checkpoint,draft,openSave,valid,type Action,type World } from './save';
import { studio,postcard } from './scene';

const get=<T extends HTMLElement=HTMLElement>(s:string)=>document.querySelector<T>(s)!;
const button=(id:string,name:string,content:string,fn:()=>void)=>{
  const b=document.createElement('button');
  b.dataset.testid=id;b.setAttribute('aria-label',name);b.textContent=content;b.onclick=fn;
  return b;
};
const el=(name:string,text='',cls='')=>{
  const o=document.createElement(name);o.textContent=text;o.className=cls;return o;
};
function icon(art:Art|undefined,glyph:string){
  if(!art?.src)return el('span',glyph);
  const img=new Image();img.alt='';img.src=art.src;img.draggable=false;
  return img;
}
const dialog=(id:string)=>get<HTMLDialogElement>('#'+id);
const menu=dialog('menu'),adult=dialog('adult'),recovery=dialog('recover'),collection=dialog('collection');
const home=get('#library'),play=get('#play'),tray=get('#choices'),stage=get<HTMLButtonElement>('#stage');
const celebration=get('[data-testid=celebration]'),drag=get('#drag'),sound=get('#sound');
let world:World,db:IDBDatabase,paint:ReturnType<typeof studio>|undefined;
let busy=false,muted=false,blocked=false,audio:AudioContext|undefined,serial=0,page=0;
let hideReward=0,hideNotice=0;
const sync=typeof BroadcastChannel==='function'?new BroadcastChannel('glimmie-world'):null;

function unlock() {
  if (muted) return;
  try {
    audio ??= new AudioContext();
    void audio.resume().catch(()=>{});
  } catch { /* Sound is optional. */ }
}
function chime(done:boolean) {
  if (muted || !audio || document.hidden) return;
  const ctx=audio;
  (done?[523,659,784,1046]:[440,587]).forEach((hz,i)=>{
    const oscillator=ctx.createOscillator(), volume=ctx.createGain(), t=ctx.currentTime+i*.14;
    oscillator.frequency.value=hz;
    volume.gain.setValueAtTime(0,t);
    volume.gain.linearRampToValueAtTime(.07,t+.025);
    volume.gain.exponentialRampToValueAtTime(.0001,t+.46);
    oscillator.connect(volume).connect(ctx.destination);
    oscillator.start(t); oscillator.stop(t+.47);
  });
}

sound.onclick=()=>{
  muted=!muted;sound.setAttribute('aria-pressed',String(muted));
  sound.textContent=muted?'🔇 Muted':'🔉 Sound';
  if(muted)void audio?.suspend();else{unlock();chime(false);}
};
function notice(text:string) {
  clearTimeout(hideNotice);
  const node=get('#feedback');node.textContent=text;node.hidden=false;
  hideNotice=window.setTimeout(()=>node.hidden=true,4300);
}
function failure(reason:string){
  blocked=true;
  get('#error').textContent=reason;
  if(!recovery.open)recovery.showModal();
}
function go(path:string){
  page=0;
  if(location.hash==='#/'+path)void render();
  else location.hash='/'+path;
}
function dots(n:number,current:number){
  const group=el('div','','dots');
  group.setAttribute('aria-hidden','true');
  for(let i=0;i<n;i++)group.append(el('span','',i===current?'current':''));
  return group;
}
function browse(game?:Game){
  play.hidden=true;home.hidden=false;home.replaceChildren();
  const items=game?.activities??games;
  const count=Math.ceil(items.length/4);
  page%=count;
  const deck=el('div','','deck');
  for(const item of items.slice(page*4,page*4+4)){
    const isGame='activities' in item;
    const path=isGame?(item.activities.length===1?item.id+'/'+item.activities[0].id:item.id):game!.id+'/'+item.id;
    const card=button((isGame?'game-':'activity-')+item.id,item.title,'',()=>go(path));
    card.className='card';
    const preview=el('span','','preview');
    preview.append(icon(item.hero,item.icon));
    card.append(preview,el('strong',item.title));
    const active=Object.entries(world.drafts).some(([key,d])=>
      (key===path||key.startsWith(path+'/'))&&d.picks.length>0&&d.picks.length<catalog.get(key)!.activity.steps.length);
    if(active)card.append(el('span','▶','mark'));
    deck.append(card);
  }
  home.append(deck);
  if(count>1){
    const pages=el('div','','pages');
    const turn=(n:number)=>{page=(page+count+n)%count;browse(game);};
    pages.append(button('previous-page','Previous page','‹',()=>turn(-1)),dots(count,page),
      button('next-page','Next page','›',()=>turn(1)));
    home.append(pages);
  }
}
function draggable(b:HTMLButtonElement,choose:()=>void){
  let pointer:number|undefined,x=0,y=0,moving=false;
  b.onpointerdown=e=>{
    if(!e.isPrimary||e.button!==0||busy)return;
    pointer=e.pointerId;x=e.clientX;y=e.clientY;moving=false;
    b.setPointerCapture(pointer);unlock();
    drag.replaceChildren(b.firstElementChild!.cloneNode(true));
  };
  b.onpointermove=e=>{
    if(pointer!==e.pointerId)return;
    if(Math.hypot(x-e.clientX,y-e.clientY)>16)moving=true;
    if(moving){drag.hidden=false;drag.style.left=e.clientX+'px';drag.style.top=e.clientY+'px';}
  };
  b.onpointerup=e=>{
    if(pointer!==e.pointerId)return;
    pointer=undefined;drag.hidden=true;
    const r=stage.getBoundingClientRect();
    if(moving&&e.clientX>r.left-16&&e.clientX<r.right+16&&e.clientY>r.top-12&&e.clientY<r.bottom+12)choose();
  };
  b.onpointercancel=b.onlostpointercapture=e=>{
    if(pointer===e.pointerId){moving=true;pointer=undefined;drag.hidden=true;}
  };
  b.onclick=e=>{if(!moving||!e.detail)choose();};
}

async function render(celebrate=false){
  if(!world||blocked)return;
  const token=++serial;
  const [gid,aid,savedRun]=location.hash.slice(2).split('/');
  const game=games.find(g=>g.id===gid);
  const key=gid+'/'+aid;
  const activity=catalog.get(key)?.activity;
  const history=world.creations.find(c=>c.key===key&&String(c.run)===savedRun);
  get('main').style.backgroundImage='url("/room/'+(game?.id??'home')+'.webp")';
  get('#brand').textContent=game?.title??'Glimmie';
  get('#back').hidden=!game;
  get('#back').onclick=()=>go(game&&activity&&game.activities.length>1?gid:'');
  get('[data-testid=coins]').textContent=String(world.coins);
  drag.hidden=true;celebration.hidden=true;clearTimeout(hideReward);
  play.removeAttribute('data-testid');
  if(!game||!activity){browse(game);return;}
  const current=history??draft(world,key),index=current.picks.length;
  const list=steps(activity,current.run),step=list[index];
  const rev=world.rev;
  const act=(action:Action)=>{if(token===serial&&!history)void commit({key,rev,action});};
  home.hidden=true;home.replaceChildren();
  paint??=studio(get('#art'));
  try{
    await (await paint)(game,activity,current,()=>serial===token);
  }catch(error){
    console.error(error);failure('This room could not open. Check WebGL and local art, then retry. Your visit is safe.');return;
  }
  if(token!==serial)return;
  play.hidden=false;tray.replaceChildren();
  const goal=get('#goal');
  goal.replaceChildren(el('span',step?.icon??'♥'),el('b',step?.goal??activity.title),
    dots(list.length,Math.min(index,list.length-1)));
  stage.disabled=!step;
  if(step){
    const hint=step.choices.find(c=>c.id===step.suggested)??step.choices[0];
    const select=(c:Choice)=>{
      if((c.cost??0)>world.coins&&!world.owned.includes(itemKey(key,c))){notice('★ '+c.cost+' • Try the free heart ♥');return;}
      act({kind:'choose',id:c.id});
    };
    stage.setAttribute('aria-label',step.goal+': '+hint.label);
    stage.onclick=()=>select(hint);
    for(const c of step.choices){
      const owned=world.owned.includes(itemKey(key,c));
      const cost=c.cost===undefined?'':owned?'Owned':c.cost===0?'Free':c.cost+' coins';
      const b=button('choice-'+c.id,c.label+(cost?', '+cost:''),'',()=>select(c));
      b.className='choice'+(hint.id===c.id?' next':'');
      b.append(icon(c.art,c.icon));
      if(c.cost!==undefined)b.append(el('small',owned?'✓':c.cost?'★ '+c.cost:'♥'));
      draggable(b,()=>select(c));
      tray.append(b);
    }
    if(index){
      const undo=button('undo','Undo last step','↶',()=>act({kind:'undo'}));
      undo.id='undo';tray.append(undo);
    }
    get('#live').textContent=activity.title+'. '+step.goal+'. '+hint.label;
  }else{
    stage.onclick=null;
    const actions=[button('done-home','Back to games','🏡',()=>go(''))];
    if(!history)actions.push(button('again','New visit','↻',()=>act({kind:'again'})));
    if(activity.photo||gid==='salon'||gid==='dress-up'){
      actions.push(button('photo','Export picture with a grown-up','📷',()=>{
        gate('Export a picture',async()=>{
          if(serial!==token)return notice('The scene changed. Try again.');
          const file=await postcard(gid);
          download(file,'Glimmie-'+gid+'-'+current.run+'.png');
          notice('PNG download requested. Check Downloads, then choose Save Image for Photos.');
        });
      }));
    }
    for(const a of actions){a.className='action';tray.append(a);}
    const earned=activity.reward??5;
    if(celebrate){
      celebration.textContent=earned?'♥ +'+earned+' ★':'♥ ✓';
      celebration.hidden=false;
      hideReward=window.setTimeout(()=>celebration.hidden=true,3900);
    }
    get('#live').textContent=activity.title+' saved.'+(celebrate&&earned?' '+earned+' coins earned.':'');
  }
  play.dataset.step=String(index);play.dataset.testid='play';
}
async function commit(intent?:Parameters<typeof checkpoint>[1]){
  if(busy||!db||blocked&&intent!=='recover'&&!(intent&&'restore' in intent))return;
  busy=true;
  if(intent)unlock();
  try{
    const result=await checkpoint(db,intent);
    world=result.world;
    const changed=result.changed;
    const paid=!!(changed&&intent&&intent!=='recover'&&'key' in intent&&intent.action.kind==='choose'&&
      draft(world,intent.key).picks.length===catalog.get(intent.key)!.activity.steps.length);
    if(changed){
      sync?.postMessage(world.rev);
      if(blocked){recovery.close();blocked=false;}
      chime(paid);
    }
    await render(paid);
  }catch(error){
    console.error(error);failure('Could not read or save your play. Nothing was reset. Retry or ask a grown-up to recover a copy.');
  }finally{busy=false;}
}

// One authorization per export or restore. No app data is transmitted to a server.
function gate(title:string,action:()=>Promise<void>|void){
  const a=12+Math.floor(Math.random()*10),b=7+Math.floor(Math.random()*10);
  const input=get<HTMLInputElement>('#answer');
  input.value='';get('#purpose').textContent=title;get('#notice').textContent='';
  get('#question').textContent='Grown-ups: '+a+' + '+b+' = ?';
  const form=get<HTMLFormElement>('#challenge');
  form.onsubmit=async e=>{
    e.preventDefault();
    if(input.value.trim()!==String(a+b)){get('#notice').textContent='Please ask a grown-up.';input.select();return;}
    form.onsubmit=null;adult.close();
    try{await action();}catch{notice('Export failed. Please retry with downloads enabled.');}
  };
  adult.showModal();input.focus();
}
function download(blob:Blob,name:string){
  const link=document.createElement('a');
  link.href=URL.createObjectURL(blob);link.download=name;document.body.append(link);link.click();link.remove();
  setTimeout(()=>URL.revokeObjectURL(link.href),45000);
}
get('#home').onclick=()=>go('');
get('#drawer').onclick=()=>menu.showModal();
get('.cancel').onclick=()=>adult.close();
document.querySelectorAll<HTMLButtonElement>('.close').forEach(b=>b.onclick=()=>b.closest('dialog')!.close());
get('#saved').onclick=()=>{
  menu.close();
  const list=get('#gallery');list.replaceChildren();
  for(const creation of [...world.creations].reverse()){
    const {game,activity}=catalog.get(creation.key)!;
    list.append(button('creation-'+creation.key+'/'+creation.run,activity.title+' '+creation.run,
      game.icon+' '+game.title+' • '+activity.title+' #'+creation.run,()=>{
        collection.close();go(creation.key+'/'+creation.run);
      }));
  }
  if(!list.children.length)list.textContent='♥';
  collection.showModal();
};
get('#backup').onclick=()=>{
  menu.close();gate('Save a backup',()=>download(new Blob([JSON.stringify(world)],{type:'application/json'}),'Glimmie.json'));
};
const file=get<HTMLInputElement>('#file');
get('#restore').onclick=()=>{menu.close();file.click();};
get('#from-file').onclick=()=>file.click();
file.onchange=async()=>{
  const f=file.files?.[0];file.value='';
  if(!f)return;
  try{
    const restore=JSON.parse(await f.text());
    if(!valid(restore))throw Error('Invalid file');
    gate('Replace progress with '+restore.creations.length+' creations and '+restore.coins+' coins?',()=>commit({restore}));
  }catch{if(blocked)get('#error').textContent='Not a valid Glimmie backup.';else notice('Not a valid backup. No changes made.');}
};
recovery.oncancel=e=>e.preventDefault();
get('#retry').onclick=()=>location.reload();
get('#rescue').onclick=()=>gate('Recover saved copy',()=>commit('recover'));
window.onhashchange=()=>{page=0;void render();};
document.addEventListener('visibilitychange',()=>{
  if(document.hidden)void audio?.suspend();
  else if(!blocked)void commit();
});
if(sync)sync.onmessage=e=>{if(e.data!==world?.rev&&!blocked)void commit();};
if(import.meta.env.PROD&&'serviceWorker' in navigator){
  navigator.serviceWorker.register('/sw.js').then(()=>navigator.serviceWorker.ready)
    .then(()=>get('#storage').textContent='Ready offline. Stored only in this browser.')
    .catch(()=>get('#storage').textContent='Offline setup unavailable.');
}
openSave().then(handle=>{db=handle;return commit();}).catch(()=>failure('Browser storage is unavailable. No visit was reset.'));
