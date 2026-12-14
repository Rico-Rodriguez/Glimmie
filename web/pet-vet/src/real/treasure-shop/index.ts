import type {RealApi} from '../api';
import './shop.css';

type Offer={id:string;route:string;cost:number;file:string};
type State={shelf:string;page:number;last:string|null};
const names:Record<string,string>={garden:'Garden',aquarium:'Aquarium','dress-up':'Dress Up',fairies:'Fairies',spa:'Spa',
  'potion-lab':'Potion Lab',bakery:'Bakery','ice-cream':'Ice Cream',pizza:'Pizza','pet-vet':'Pet Vet',salon:'Salon',tidy:'Tidy'};
const rooms=Object.keys(names);
const base='/room/treasure-shop/';
const title=(offer:Offer)=>offer.id.split('/')[1].replace(/^[hp]_/,'').replace(/([A-Z])/g,' $1').replace(/^./,c=>c.toUpperCase()).toLowerCase().replace(/^./,c=>c.toUpperCase());
const picture=(offer:Offer)=>'<img draggable="false" src="'+base+offer.file+'" alt="">';
export function valid(value:unknown){
  const s=value as State;
  return !!s&&['all','owned',...rooms].includes(s.shelf)&&Number.isInteger(s.page)&&s.page>=0&&s.page<8&&
    (s.last===null||typeof s.last==='string'&&/^[a-z]+\/[a-zA-Z0-9_]{1,80}$/.test(s.last));
}
export async function mount(root:HTMLElement,api:RealApi){
  const el=document.createElement('section');el.className='ts-shop';root.replaceChildren(el);
  const items:Offer[]=await fetch(base+'catalog.json').then(r=>r.json());
  if(!el.isConnected)return ()=>{};
  let s:State=api.read()??{shelf:'all',page:0,last:null};
  const filters=['all','owned',...rooms];
  const filterPages=Math.ceil(filters.length/4);
  let filterPage=Math.floor(filters.indexOf(s.shelf)/4);
  let preview:Offer|undefined,busy=false,alive=true,celebrate=false;
  let pages=1;
  const price=(o:Offer)=>api.owns(o.id)?'✓':'<span class="ts-coin">★</span> '+o.cost;
  function draw(returnTo?:string){
    if(!alive)return;
    const focus=returnTo??(document.activeElement as HTMLElement)?.dataset.ts;
    const rank=(o:Offer)=>api.owns(o.id)?2:api.coins()>=o.cost?0:1;
    const listed=items.filter(o=>s.shelf==='all'||s.shelf===o.route||s.shelf==='owned'&&api.owns(o.id)).sort((a,b)=>rank(a)-rank(b));
    pages=Math.max(1,Math.ceil(listed.length/4));s.page=Math.min(s.page,pages-1);
    const shown=listed.slice(4*s.page,4*s.page+4);
    const shelf=(id:string,label:string,inside:string)=>`<button data-ts="filter:${id}" aria-label="${label} shelf" aria-pressed="${s.shelf===id}">${inside}</button>`;
    const tabs=filters.slice(filterPage*4,filterPage*4+4).map(id=>{
      if(id==='all')return shelf(id,'All','✦');
      if(id==='owned')return shelf(id,'Owned','✓');
      const icon=id==='pet-vet'?'pet-vet/patient-puppy-happy':id==='bakery'?'bakery-real/cust_bear-base':id+'/icon';
      return shelf(id,names[id],`<img src="/room/${icon}.webp" alt="" draggable="false">`);
    }).join('');
    const cards=shown.map(o=>`<button data-ts="inspect:${o.id}" aria-label="${title(o)}, ${names[o.route]}, ${api.owns(o.id)?'owned':o.cost+' coins'}">
        ${picture(o)}<b>${price(o)}</b><small>${names[o.route]}</small></button>`).join('');
    const o=preview,owned=o&&api.owns(o.id),enough=o&&api.coins()>=o.cost;
    let pop='';
    if(o){
      pop=`<dialog aria-label="${title(o)}" class="${celebrate?'ts-bought':''}">
        <button data-ts="close" aria-label="Close">×</button><h2>${title(o)}</h2>${picture(o)}
        <strong>${price(o)}</strong>
        ${owned?`<button class="ts-buy" data-ts="play" aria-label="Play ${names[o.route]}">▶ ${names[o.route]}</button>`:
        enough?`<button class="ts-buy" data-ts="buy" aria-label="Buy ${title(o)} for ${o.cost} play coins">✓ <span class="ts-coin">★</span> ${o.cost}</button>`:
        `<p role="status">${o.cost-api.coins()} more play coins</p><button class="ts-buy" data-ts="close" aria-label="Back to shelf">↶</button>`}</dialog>`;
    }
    el.innerHTML=`<header><button data-ts="home" aria-label="Home">⌂</button><button data-ts="mute" aria-label="Sound">${api.muted()?'♩̸':'♫'}</button>
      <h1>Treasure Shop</h1><output data-testid="shop-coins"><span class="ts-coin">★</span> ${api.coins()}</output></header>
      <nav aria-label="Game shelves">
        <button data-ts="backShelf" aria-label="Previous shelves">‹</button>
        ${tabs}
        <button data-ts="forwardShelf" aria-label="Next shelves">›</button>
        <span class="ts-pages" aria-live="polite">Shelf group ${filterPage+1} of ${filterPages}</span>
      </nav>
      <div class="ts-wares">${cards||'<div class="ts-empty"><p>No treasures yet</p><button data-ts="filter:all">Browse treasures</button></div>'}</div>
      <footer><button data-ts="prev" aria-label="Earlier treasures" ${pages===1?'disabled':''}>‹</button>
      <span>${s.page+1} / ${pages}</span><button data-ts="next" aria-label="More treasures" ${pages===1?'disabled':''}>›</button></footer>${pop}`;
    const modal=el.querySelector('dialog');
    if(modal){modal.oncancel=e=>{e.preventDefault();void onAction('close');};modal.showModal();}
    else if(focus)el.querySelector<HTMLElement>('[data-ts="'+focus+'"]')?.focus({preventScroll:true});
  }
  async function onAction(key:string){
    if(!alive||busy)return;
    const [action,id]=key.split(':');
    if(action==='home'){api.home();return;}
    if(action==='mute'){api.toggleMute();draw();return;}
    if(action==='backShelf'||action==='forwardShelf'){
      filterPage=(filterPage+(action==='forwardShelf'?1:-1)+filterPages)%filterPages;
      api.sound('flip');draw();return;
    }
    if(action==='inspect'){
      preview=items.find(o=>o.id===id);celebrate=false;draw();
      api.sound(preview&&api.coins()<preview.cost&&!api.owns(id)?'boing':'tap');return;
    }
    if(action==='close'){
      const item=preview?.id;
      preview=undefined;draw('inspect:'+item);
      if(!el.contains(document.activeElement))el.querySelector<HTMLElement>('.ts-wares button')?.focus();
      return;
    }
    if(action==='play'&&preview&&api.owns(preview.id)){location.hash='/'+preview.route;return;}
    if(action==='buy'&&preview&&!api.owns(preview.id)&&api.coins()>=preview.cost){
      const chosen=preview;busy=true;
      const next={...s,last:chosen.id};
      const ok=await api.purchase(next,chosen.id,chosen.cost);
      busy=false;if(!alive)return;
      if(ok){s=next;celebrate=true;api.sound('till');}
      draw();return;
    }
    if(action==='filter'){s.shelf=id;s.page=0;filterPage=Math.floor(filters.indexOf(id)/4);}
    else if(action==='next')s.page=(s.page+1)%pages;
    else if(action==='prev')s.page=(s.page+pages-1)%pages;
    else return;
    api.sound('flip');draw();await api.save(s);
  }
  el.onclick=e=>{const key=(e.target as Element).closest<HTMLElement>('[data-ts]')?.dataset.ts;if(key)void onAction(key);};
  const unlisten=api.onChange(()=>{if(!busy)draw();});
  draw();
  await Promise.all([...el.querySelectorAll('img')].map(i=>i.decode().catch(()=>{})));
  el.dataset.testid='treasure-shop-ready';
  return ()=>{alive=false;unlisten();el.remove();};
}
