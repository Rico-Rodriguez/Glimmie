import type {RealApi} from '../api';
import './book.css';
type Page={id:string;ids:string[];color:string};
type Mark={chapter:string;leaf:number;seen:string[]};
const base='/room/sticker-book/';
export function valid(s:unknown):boolean{
  const v=s as Mark;
  return !!v&&typeof v.chapter==='string'&&/^[a-z-]+$/.test(v.chapter)&&Number.isInteger(v.leaf)&&v.leaf>=0&&v.leaf<=4&&
    Array.isArray(v.seen)&&v.seen.every(x=>typeof x==='string'&&/^[a-z-]+\/[a-zA-Z0-9_-]+$/.test(x))&&new Set(v.seen).size===v.seen.length;
}
function label(id:string){
  return id.replace(/([a-z])([A-Z])/g,'$1 $2').replaceAll('-',' ').replace(/\b[a-z]/g,c=>c.toUpperCase());
}
function el(cls:string,text=''){
  const d=document.createElement('div');d.className='sb-'+cls;d.textContent=text;return d;
}
function icon(path:string){
  const i=new Image();i.src=path;i.alt='';i.draggable=false;return i;
}
function press(id:string,hint:string,content:string|HTMLElement,action:()=>void){
  const b=document.createElement('button');b.type='button';
  b.dataset.testid=id;b.setAttribute('aria-label',hint);b.append(content);b.onclick=action;return b;
}
export async function mount(root:HTMLElement,api:RealApi){
  const all:Page[]=await (await fetch(base+'book.json')).json();
  const pages=all.filter(p=>api.available?.(p.id)??true);
  const cover=el('cover'),spread=el('spread'),tabs=el('ribbons'),bar=el('bar');
  const heard=el('live');heard.setAttribute('role','status');
  const reduced=matchMedia('(prefers-reduced-motion: reduce)');
  const marked=new Set<string>();
  // Compare with the last queued turn, even while IndexedDB is still saving it.
  let submitted=JSON.stringify(api.read());
  let mark:Mark=api.read()??{chapter:'pet-vet',leaf:0,seen:[]};
  let index=Math.max(0,pages.findIndex(p=>p.id===mark.chapter)),dead=false;
  const earned=(p:Page)=>new Set<string>(api.discoveries?.(p.id)??api.readRoom(p.id)?.finds??[]);
  const unseen=(p:Page)=>{const ids=earned(p);return p.ids.findIndex(k=>ids.has(k)&&!mark.seen.includes(p.id+'/'+k));};
  const newest=pages.findIndex(p=>unseen(p)!==-1);
  if(newest!==-1){index=newest;mark.leaf=Math.floor(unseen(pages[index])/4);}
  cover.append(bar,spread,tabs,heard);root.replaceChildren(cover);
  const close=press('album-home','Home','⌂',()=>{api.sound('flip');api.home();});
  const mute=press('album-sound','Sound',api.muted()?'♩ ×':'♫',()=>{
    mute.textContent=api.toggleMute()?'♩ ×':'♫';mute.setAttribute('aria-pressed',String(!api.muted()));api.sound('tap');
  });
  mute.setAttribute('aria-pressed',String(!api.muted()));
  bar.append(close,icon(base+'icon.webp'),el('heading','Sticker Book'),mute);
  const path=(p:Page,k:string)=>base+p.id+'-'+k+'.webp';
  function open(n:number,leaf=0){
    marked.clear();
    index=(n+pages.length)%pages.length;
    const p=pages[index];
    mark.leaf=leaf<0?Math.floor((p.ids.length-1)/4):leaf;
    api.sound(p.ids.every(k=>earned(p).has(k))?'sparkle':'flip');draw(true);
  }
  function draw(turn=false){
    if(dead)return;
    const focus=(document.activeElement as HTMLElement)?.dataset?.testid;
    const p=pages[index],got=earned(p),count=p.ids.filter(k=>got.has(k)).length;
    mark.chapter=p.id;mark.leaf=Math.min(mark.leaf,Math.floor((p.ids.length-1)/4));
    spread.style.setProperty('--paper',p.color);spread.replaceChildren();tabs.replaceChildren();
    const plate=el('plate'),sheet=el('sheet'),grid=el('grid');
    sheet.dataset.testid='album-sheet';sheet.dataset.chapter=p.id;
    const chapterIcon=p.id==='pet-vet'?'/room/pet-vet/patient-puppy-happy.webp':p.id==='bakery'?'/room/bakery-real/cust_bear-base.webp':'/room/'+p.id+'/icon.webp';
    const launch=press('album-source','Play '+label(p.id),icon(chapterIcon),()=>{location.hash='/'+p.id;});
    launch.className='sb-arch';launch.append(el('play','▶ Play'));
    const stars=el('stars');
    p.ids.forEach(k=>stars.append(el(got.has(k)?'gold':'hollow',got.has(k)?'★':'☆')));
    stars.setAttribute('aria-hidden','true');
    const score=el('count',count+' / '+p.ids.length);score.dataset.testid='album-count';
    plate.append(launch,el('title',label(p.id)),score,stars);
    if(count===p.ids.length)plate.append(el('crown','♛'));
    for(const key of p.ids.slice(mark.leaf*4,mark.leaf*4+4)){
      const full=p.id+'/'+key,found=got.has(key);
      if(found&&!mark.seen.includes(full)){marked.add(full);mark.seen.push(full);}
      const hint=found?label(key):'Mystery sticker '+(p.ids.indexOf(key)+1);
      const picture=icon(path(p,key));
      const tile=press('sticker-'+key,hint,picture,()=>{
        api.sound(found?'pop':'tap');heard.textContent=hint;
        if(!reduced.matches){
          const amp=found?10:5;
          picture.getAnimations().forEach(a=>a.cancel());
          picture.animate([0,1,-.85,.63,-.45,.22,0].map((x,i)=>({transform:'rotate('+x*amp+'deg) scale('+(1+(found?.12:0)*Math.sin(i*Math.PI/6))+')'})),{duration:600});
        }
      });
      tile.className=found?'sb-found':'sb-missing';tile.dataset.found=String(found);
      if(!found)tile.append(el('hint','?'));
      if(marked.has(full)){tile.append(el('new','✦'));tile.setAttribute('aria-label','New: '+hint);}
      grid.append(tile);
    }
    const footer=el('footer');
    const leaves=Math.ceil(p.ids.length/4);
    footer.append(press('album-previous','Previous page','‹',()=>mark.leaf?open(index,mark.leaf-1):open(index-1,-1)),
      el('dots',Array.from({length:leaves},(_,i)=>i===mark.leaf?'●':'○').join(' ')),
      press('album-next','Next page','›',()=>mark.leaf+1<leaves?open(index,mark.leaf+1):open(index+1)));
    sheet.append(grid,footer);spread.append(plate,el('spine'),sheet);
    const first=Math.floor(index/4)*4;
    if(pages.length>4)tabs.append(press('album-tabs-back','Previous chapters','‹',()=>open(first-1)));
    pages.slice(first,first+4).forEach((other,j)=>{
      const firstNew=unseen(other),ids=earned(other),complete=other.ids.every(k=>ids.has(k));
      const tab=press('chapter-'+other.id,label(other.id)+(firstNew!==-1?', new stickers':complete?', complete':''),icon(path(other,other.ids[0])),
        ()=>open(first+j,firstNew===-1?0:Math.floor(firstNew/4)));
      tab.style.backgroundColor=other.color;tab.setAttribute('aria-pressed',String(first+j===index));
      if(firstNew!==-1||complete)tab.append(el('badge',firstNew!==-1?'✦':'♛'));
      tabs.append(tab);
    });
    if(pages.length>4)tabs.append(press('album-tabs-next','Next chapters','›',()=>open(first+4)));
    if(turn&&!reduced.matches)sheet.animate([{transform:'perspective(960px) rotateY(-19deg)'},{transform:'perspective(960px) rotateY(0)'}],{duration:290,easing:'ease-out'});
    if(focus)cover.querySelector<HTMLButtonElement>('[data-testid="'+focus+'"]')?.focus({preventScroll:true});
    const next=JSON.stringify(mark);
    if(submitted!==next){submitted=next;void api.save(mark);}
  }
  draw();
  const off=api.onChange(()=>draw());
  return ()=>{dead=true;off();cover.remove();};
}
