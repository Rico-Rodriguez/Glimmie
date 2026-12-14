import './shell.css';
import {archives,discoveries,open,transact,type Room} from './storage';
import type {RealApi} from './api';
import {mountVet,validVet} from './vet';
import {mountBakery,validBakery} from './bakery';

const get=<T extends HTMLElement=HTMLElement>(selector:string)=>document.querySelector<T>(selector)!;
const root=get('#root');
const recover=get<HTMLDialogElement>('#protection'),family=get<HTMLDialogElement>('#family'),adult=get<HTMLDialogElement>('#adult');
type RoomModule={mount:(root:HTMLElement,api:RealApi)=>Promise<()=>void>|(()=>void);valid:(x:unknown)=>boolean};
const rooms:Record<string,RoomModule>={
  'pet-vet':{mount:mountVet,valid:validVet},bakery:{mount:mountBakery,valid:validBakery}
};
const titles:Record<string,string>={'pet-vet':'Pet Vet',bakery:'Bakery','dress-up':'Dress Up',fairies:'Fairies',
  salon:'Salon',spa:'Spa',tidy:'Tidy',garden:'Garden',aquarium:'Aquarium','ice-cream':'Ice Cream',
  pizza:'Pizza','potion-lab':'Potion Lab','sticker-book':'Sticker Book','treasure-shop':'Treasure Shop'};
const modules=import.meta.glob<RoomModule>('./*/index.ts',{eager:true});
for(const [path,mod] of Object.entries(modules)){
  const room=path.split('/')[1];
  if(!Object.hasOwn(titles,room)||typeof mod.mount!=='function'||typeof mod.valid!=='function')
    throw Error('Unregistered room: '+room);
  rooms[room]=mod;
}
const checks=Object.fromEntries(Object.entries(rooms).map(([key,mod])=>[key,mod.valid]));
let page=0;
let book:Awaited<ReturnType<typeof transact>>,db:IDBDatabase;
let dispose:(()=>void)|void;
let muted=false,blocked=false;
let current:Room|undefined;
let mount=0;
let pending=Promise.resolve();
const listeners=new Set<(snapshot:any)=>void>();
const channel=typeof BroadcastChannel==='function'?new BroadcastChannel('glimmie-real-v1'):null;
const sounds=new Map<string,HTMLAudioElement>();
function stop(){for(const s of sounds.values())s.pause();}
function protect(e:unknown){
  blocked=true;stop();
  get('#problem').textContent=e instanceof Error?e.message:'Storage unavailable. Check browser permissions.';
  if(!recover.open)recover.showModal();
}

function makeApi(room:Room,token:number):RealApi{
  async function commit(value:any,award?:import('./api').Award,purchase?:{id:string;cost:number}){
      const data=structuredClone(value);
      if(blocked||token!==mount)return false;
      // Queue the snapshot itself, not mutable live game objects. A failed write freezes
      // later changes, and an unseen cross-tab revision is never replaced.
      const result=pending.then(async()=>{
        if(blocked)return false;
        if(purchase&&(room!=='treasure-shop'||purchase.cost>book.coins||Object.hasOwn(book.purchases??{},purchase.id)))return false;
        try{
          book=await transact(db,checks,{room,data,award,purchase,rev:book.rev});
          channel?.postMessage(book.rev);
          return true;
        }catch(e){protect(e);return false;}
      });
      pending=result.then(()=>{});
      return result;
    }
  return {
    coins:()=>book.coins,
    read:()=>structuredClone(book.games[room]??null),
    home:()=>{if(token===mount)location.hash='/';},
    sound(id){
      if(muted||document.hidden||token!==mount||blocked)return;
      const src='/room/'+room+'/'+id+'.wav';
      const s=sounds.get(src)??new Audio(src);sounds.set(src,s);
      s.volume=.58;s.currentTime=0;void s.play().catch(()=>{});
    },
    muted:()=>muted,
    toggleMute(){muted=!muted;root.classList.toggle('muted',muted);if(muted)stop();return muted;},
    onChange(fn){listeners.add(fn);return ()=>listeners.delete(fn);},
    discoveries:id=>discoveries(book,id),
    available:id=>Object.hasOwn(rooms,id),
    readRoom:id=>Object.hasOwn(book.games,id)?structuredClone(book.games[id]):null,
    owns:id=>Object.hasOwn(book.purchases??{},id),
    save:(data,award)=>commit(data,award),
    purchase:(data,id,cost)=>commit(data,undefined,{id,cost})
  };
}

async function route(){
  const token=++mount;
  dispose?.();dispose=undefined;listeners.clear();stop();
  root.replaceChildren();
  await pending;
  if(blocked||token!==mount)return;
  const path=location.hash.slice(2).split('/')[0];
  if(Object.hasOwn(rooms,path)){
    current=path;
    const api=makeApi(path,token);
    // A room may finish fetching art after Back or Home. Keep late DOM writes
    // in its own detached host, and ignore failures from superseded routes.
    const host=document.createElement('div');
    host.className='real-room';
    root.append(host);
    document.title=titles[path]+' • Glimmie';
    page=Math.floor(Object.keys(titles).indexOf(path)/4);
    let stopRoom:()=>void;
    try{stopRoom=await rooms[path].mount(host,api);}
    catch(error){if(token===mount)throw error;return;}
    if(token===mount)dispose=stopRoom;
    else stopRoom?.();
    return;
  }
  current=undefined;
  document.title='Glimmie • Storybook';
  const keys=Object.keys(titles).filter(k=>Object.hasOwn(rooms,k));
  const pages=Math.ceil(keys.length/4);
  const icons:Record<string,string>={'pet-vet':'pet-vet/patient-puppy-happy.webp',bakery:'bakery-real/cust_bear-base.webp'};
  root.innerHTML='<section class="real-shelf"><header><h1>Glimmie</h1><span class="purse" aria-label="Coins">'+book.coins+'</span></header><div class="real-pair"></div><div class="real-pages"></div>'+
    '<nav><button id="earlier" aria-label="Previous rooms">‹</button><button id="grown" aria-label="Grown-ups">Grown-ups</button>'+
    '<button id="later" data-testid="next-page" aria-label="Next rooms">›</button></nav></section>';
  const panel=get('.real-pair');
  const show=()=>{
    panel.replaceChildren();
    const dots=get('.real-pages');
    dots.replaceChildren();
    for(let i=0;i<pages;i++){const dot=document.createElement('i');if(i===page)dot.className='active';dots.append(dot);}
    dots.setAttribute('aria-label','Page '+(page+1)+' of '+pages);
    for(const id of keys.slice(page*4,page*4+4)){
      const btn=document.createElement('button'),pic=new Image();
      pic.alt='';pic.src='/room/'+(icons[id]??id+'/icon.webp');
      btn.dataset.testid='game-'+id;btn.setAttribute('aria-label',titles[id]);btn.append(pic,titles[id]);
      btn.onclick=()=>location.hash='/'+id;
      if(id==='sticker-book'){
        const seen=book.games[id]?.seen??[];
        const fresh=keys.some(k=>discoveries(book,k).some(find=>!seen.includes(k+'/'+find)));
        if(fresh){btn.classList.add('sb-unseen');btn.setAttribute('aria-label','Sticker Book, new stickers');}
      }
      panel.append(btn);
    }
  };
  for(const [id,step] of [['earlier',-1],['later',1]] as const){
    const b=get('#'+id);b.hidden=pages===1;b.onclick=()=>{page=(page+step+pages)%pages;show();};
  }
  root.querySelector<HTMLElement>('.real-shelf')!.onkeydown=e=>{
    if(e.key!=='ArrowLeft'&&e.key!=='ArrowRight')return;
    e.preventDefault();
    const active=panel.contains(document.activeElement);
    get(e.key==='ArrowLeft'?'#earlier':'#later').click();
    if(active)panel.querySelector('button')?.focus();
  };
  show();
  get('#grown').onclick=()=>family.showModal();
}
if(channel)channel.onmessage=async event=>{
  await pending;
  if(blocked||!db||event.data===book?.rev)return;
  try{
    const other=await transact(db,checks);
    if(current&&JSON.stringify(other.games[current])!==JSON.stringify(book.games[current])){
      protect(Error('A newer visit is saved in another tab. Reopen to continue.'));return;
    }
    // Never rebase a captured gesture onto a newer snapshot behind its back.
    // Other-room changes can update the purse only when no local mutation is queued.
    if(other.rev>book.rev){
      book=other;
      const purse=root.querySelector('.purse');
      if(purse)purse.textContent=String(book.coins);
      if(current&&current!=='pet-vet'&&current!=='bakery')
        for(const fn of listeners)fn(structuredClone(book.games[current]??null));
    }
  }catch(e){protect(e);}
};
function gate(reason:string,action:()=>void|Promise<void>){
  const x=12+Math.floor(Math.random()*14),y=7+Math.floor(Math.random()*9);
  const answer=get<HTMLInputElement>('#answer');
  get('#reason').textContent=reason;get('#real-question').textContent='Grown-ups: '+x+' + '+y+' = ?';
  answer.value='';get('#invalid').textContent='';
  const form=get<HTMLFormElement>('#adult form');
  form.onsubmit=async e=>{
    e.preventDefault();
    if(answer.value.trim()!==String(x+y)){get('#invalid').textContent='Ask a grown-up to try again.';answer.select();return;}
    form.onsubmit=null;adult.close();
    try{await action();}catch(e){protect(e);}
  };
  adult.showModal();answer.focus();
}
get('#dismiss').onclick=()=>family.close();
get('#cancel').onclick=()=>adult.close();
function download(value:typeof book){
  const link=document.createElement('a');
  link.download='Glimmie-Storybook.json';
  link.href=URL.createObjectURL(new Blob([JSON.stringify(value)],{type:'application/json'}));
  document.body.append(link);link.click();link.remove();
  setTimeout(()=>URL.revokeObjectURL(link.href),30000);
  get('#ready').textContent='Download requested. Check Files before clearing data.';
}
get('#backup').onclick=()=>gate('Download a backup',()=>download(book));
get('#archives').onclick=()=>gate('View protected local copies',async()=>{
  const list=get('#copies');list.replaceChildren();
  for(const copy of await archives(db,checks)){
    const button=document.createElement('button');
    button.textContent='Download revision '+copy.rev+' • '+copy.coins+' coins';
    button.onclick=()=>download(copy);
    list.append(button);
  }
  if(!list.children.length)list.textContent='No earlier imports on this device.';
});
family.onclose=()=>get('#copies').replaceChildren();
const file=get<HTMLInputElement>('#file');
get('#restore').onclick=get('#recover-file').onclick=()=>file.click();
file.onchange=async()=>{
  const f=file.files?.[0];file.value='';
  if(!f)return;
  gate('Replace all rooms, coins and treasures with this backup?',async()=>{
    await transact(db,checks,{restore:JSON.parse(await f.text())});
    location.reload();
  });
};
recover.oncancel=e=>e.preventDefault();
get('#retry').onclick=()=>location.reload();
get('#recover').onclick=()=>gate('Recover saved copy',async()=>{
  await transact(db,checks,{recover:true});location.reload();
});
document.addEventListener('visibilitychange',()=>{if(document.hidden)stop();});
if(import.meta.env.PROD&&'serviceWorker' in navigator){
  navigator.serviceWorker.register('/sw.js').then(()=>navigator.serviceWorker.ready)
    .then(()=>get('#ready').textContent='Ready offline. Saves stay in this browser. Keep a backup.')
    .catch(()=>get('#ready').textContent='Offline setup unavailable.');
}
(async()=>{
  db=await open();book=await transact(db,checks);
  window.onhashchange=()=>void route().catch(protect);
  await route();
})().catch(protect);
