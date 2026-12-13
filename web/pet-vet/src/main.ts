import { clinic } from './scene';
import { checkpoint, initial, openSave, valid, type Visit } from './save';

const get=<T extends HTMLElement = HTMLElement>(selector:string)=>document.querySelector<T>(selector)!;
const tools=[...document.querySelectorAll<HTMLButtonElement>('.tool')];
const paw=get<HTMLButtonElement>('#paw'), menu=get<HTMLDialogElement>('#menu');
const live=get('#live'), award=get('[data-testid=celebration]'), drag=get<HTMLImageElement>('#drag');
const storage=get('#storage'), sound=get('#sound');
const sync = typeof BroadcastChannel==='function' ? new BroadcastChannel('pet-vet') : null;
let db:IDBDatabase, pose:Awaited<ReturnType<typeof clinic>>, state:Visit=initial;
let busy=false, muted=false, problem=false, audio:AudioContext|undefined;
let hideReward=0;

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
  muted=!muted; sound.setAttribute('aria-pressed',String(muted));
  sound.setAttribute('aria-label',muted?'Unmute':'Mute');
  if (muted) void audio?.suspend(); else {unlock(); chime(false);}
};

function show(s:Visit, celebrate=false) {
  state=s;
  pose(s.step,celebrate);
  get('[data-testid=coins]').textContent=String(s.coins);
  paw.disabled=s.step===2;
  paw.setAttribute('aria-label',s.step===0?'Clean bunny’s paw':'Cover bunny’s paw');
  tools.forEach((tool,i)=>{
    tool.disabled=s.step!==i;
    tool.classList.toggle('done',s.step>i);
    document.querySelectorAll('.progress span')[i].classList.toggle('full',s.step>i);
  });
  live.textContent=['Swab the scrape on bunny’s paw.','Now put the bandage on bunny’s paw.',
    celebrate?'Bunny feels better! Five coins earned.':'Bunny is all better.'][s.step];
  get('#again').hidden=s.step!==2;
  clearTimeout(hideReward);
  award.hidden=!celebrate;
  if (celebrate) hideReward=window.setTimeout(()=>award.hidden=true,3800);
}
function failed(message:string) {
  problem=true;
  storage.textContent=message;
  get('#again').hidden=true;
  get<HTMLButtonElement>('#backup').disabled=true;
  get('#resume').textContent='Retry';
  if (!menu.open) menu.showModal();
}
async function change(expected?:Visit, restore?:Visit) {
  if (busy || !db || !pose) return;
  busy=true;
  try {
    const result=await checkpoint(db,expected,restore);
    const paid=result.changed && !restore && result.state.step===2;
    show(result.state,paid);
    if (result.changed) {
      sync?.postMessage('saved');
      if (!restore) chime(paid);
    }
    if (restore && result.changed) location.reload();
  } catch {
    failed('Could not read or save this visit. Your data was not reset. Check browser storage or restore a copy.');
  } finally { busy=false; }
}
function treat(index:number) {
  if (problem || busy || state.step!==index || index===2) return;
  unlock();
  void change(state);
}
paw.onclick=()=>treat(state.step);
let pointer:number|undefined;
tools.forEach((tool,i)=>{
  let startX=0,startY=0,dragged=false;
  tool.onpointerdown=e=>{
    if (!e.isPrimary || e.button!==0 || pointer!==undefined || tool.disabled) return;
    pointer=e.pointerId;
    tool.setPointerCapture(pointer);
    startX=e.clientX; startY=e.clientY;
    dragged=false;
    drag.src=tool.querySelector('img')!.src;
    unlock();
  };
  tool.onpointermove=e=>{
    if (pointer!==e.pointerId || !tool.hasPointerCapture(e.pointerId)) return;
    if (Math.hypot(e.clientX-startX,e.clientY-startY)>15) dragged=true;
    if (dragged) {
      drag.hidden=false;
      drag.style.left=e.clientX+'px';
      drag.style.top=e.clientY+'px';
    }
  };
  tool.onpointerup=e=>{
    if (pointer!==e.pointerId) return;
    pointer=undefined;
    drag.hidden=true;
    if (dragged) {
      const r=paw.getBoundingClientRect();
      const distance=Math.hypot(e.clientX-r.left-r.width/2,e.clientY-r.top-r.height/2);
      if (distance<=Math.max(60,r.width)) treat(i);
    }
  };
  tool.onlostpointercapture=tool.onpointercancel=e=>{
    if (pointer===e.pointerId) {
      pointer=undefined; drag.hidden=true; dragged=true;
    }
  };
  tool.onclick=e=>{ if (!dragged || e.detail===0) treat(i); };
});
get('#home').onclick=()=>menu.showModal();
menu.onclose=()=>{
  if (problem) { location.reload(); return; }
  if (menu.returnValue==='again' && state.step===2) void change(state);
  menu.returnValue='';
};
get('#backup').onclick=()=>{
  if (!confirm('Grown-ups: save a copy of this visit to Files?')) return;
  const a=document.createElement('a');
  a.href=URL.createObjectURL(new Blob([JSON.stringify(state)],{type:'application/json'}));
  a.download='pet-vet.json'; a.click();
  setTimeout(()=>URL.revokeObjectURL(a.href),5000);
};
const file=get<HTMLInputElement>('#file');
get('#restore').onclick=()=>file.click();
file.onchange=async()=>{
  const chosen=file.files?.[0];
  if (!chosen) return;
  file.value='';
  try {
    if (chosen.size>2048) throw Error();
    const next:Visit=JSON.parse(await chosen.text());
    if (!valid(next)) throw Error();
    if (confirm('Grown-ups: replace this visit with '+['scrape','clean paw','healed bunny'][next.step]+' and '+next.coins+' coins?'))
      await change(state,next);
  } catch { storage.textContent='Not a valid Pet Vet backup. Nothing changed.'; }
};
document.addEventListener('visibilitychange',()=>{
  if (document.hidden) void audio?.suspend();
  else if (!problem) void change();
});
if (sync) sync.onmessage=()=>{if (!problem) void change();};
if (import.meta.env.PROD && 'serviceWorker' in navigator) {
  navigator.serviceWorker.register('/sw.js').then(()=>navigator.serviceWorker.ready)
    .then(()=>{if (!problem) storage.textContent='Ready offline.';}).catch(()=>{});
}
async function start() {
  try { pose=await clinic(get('#art')); }
  catch (error) { console.error(error); failed('This clinic needs WebGL and its room art. Try a supported browser.'); return; }
  try { db=await openSave(); await change(); }
  catch { failed('Cannot open this browser’s save. Check site storage and retry.'); }
}
void start();
