import './shell.css';
import {archives,open,transact,type Room} from './storage';
import type {RealApi} from './api';
import {mountVet,validVet} from './vet';
import {mountBakery,validBakery} from './bakery';

const get=<T extends HTMLElement=HTMLElement>(selector:string)=>document.querySelector<T>(selector)!;
const root=get('#root');
const recover=get<HTMLDialogElement>('#protection'),family=get<HTMLDialogElement>('#family'),adult=get<HTMLDialogElement>('#adult');
const checks={'pet-vet':validVet,bakery:validBakery};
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
  return {
    coins:()=>book.coins,
    read:()=>structuredClone(book.games[room]??null),
    home:()=>{location.hash='/';},
    sound(id){
      if(muted||document.hidden||token!==mount||blocked)return;
      const src='/room/'+room+'/'+id+'.wav';
      const s=sounds.get(src)??new Audio(src);sounds.set(src,s);
      s.volume=.58;s.currentTime=0;void s.play().catch(()=>{});
    },
    muted:()=>muted,
    toggleMute(){muted=!muted;if(muted)stop();return muted;},
    onChange(fn){listeners.add(fn);return ()=>listeners.delete(fn);},
    async save(value,award){
      const data=structuredClone(value);
      if(blocked||token!==mount)return false;
      // Queue the snapshot itself, not mutable live game objects. A failed write freezes
      // later changes, and an unseen cross-tab revision is never replaced.
      const result=pending.then(async()=>{
        if(blocked)return false;
        try{
          book=await transact(db,checks,{room,data,award,rev:book.rev});
          channel?.postMessage(book.rev);
          return true;
        }catch(e){protect(e);return false;}
      });
      pending=result.then(()=>{});
      return result;
    }
  };
}

async function route(){
  const token=++mount;
  dispose?.();dispose=undefined;listeners.clear();stop();
  root.replaceChildren();
  await pending;
  if(blocked||token!==mount)return;
  const path=location.hash.slice(2).split('/')[0];
  if(path==='pet-vet'||path==='bakery'){
    current=path;
    const api=makeApi(path,token);
    const stopRoom=await (path==='pet-vet'?mountVet(root,api):mountBakery(root,api));
    if(token===mount)dispose=stopRoom;
    else stopRoom?.();
    return;
  }
  current=undefined;
  root.innerHTML='<section class="real-shelf"><h1>Glimmie</h1><div class="real-pair">'+
    '<button data-testid="game-pet-vet" aria-label="Pet Vet"><img src="/room/pet-vet/patient-puppy-happy.webp" alt="">Pet Vet</button>'+
    '<button data-testid="game-bakery" aria-label="Bakery"><img src="/room/bakery-real/cust_bear-base.webp" alt="">Bakery</button>'+
    '</div><button id="grown" aria-label="Grown-ups">Grown-ups</button></section>';
  get('[data-testid=game-pet-vet]').onclick=()=>location.hash='/pet-vet';
  get('[data-testid=game-bakery]').onclick=()=>location.hash='/bakery';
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
    if(other.rev>book.rev)book=other;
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
  link.download='Glimmie-Clinic-Bakery.json';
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
  gate('Replace both games with this backup?',async()=>{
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
