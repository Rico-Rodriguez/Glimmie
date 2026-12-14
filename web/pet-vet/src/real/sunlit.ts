import type {RealApi,Award} from './api';
import './sunlit.css';
export type Hit={x:number;y:number;drag:boolean;distance:number;hold:number;target:string};
export const clamp=(x:number,l:number,h:number)=>Math.max(l,Math.min(h,x));
export const int=(v:number,l:number,h:number)=>Number.isInteger(v)&&v>=l&&v<=h;
export const uuid=(v:unknown)=>typeof v==='string'&&/^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/.test(v);
export const uid=()=>crypto.randomUUID();
export const words=(v:string)=>v.replace(/([a-z])([A-Z])/g,'$1 $2').replaceAll('_',' ').replaceAll('-',' ');
export const btn=(id:string,label:string,body='',cls='',style='')=>'<button data-do="'+id+'" aria-label="'+label+'" class="'+cls+'" style="'+style+'">'+(body||label)+'</button>';
export const pos=(x:number,y:number,w:number,h:number)=>'left:'+x+'%;top:'+y+'%;width:'+w+'%;height:'+h+'%;';
export const page=(html:string[],p:number,prefix='page')=>{
  const n=Math.ceil(html.length/4);p=clamp(p,0,Math.max(0,n-1));
  return '<div class="sn-cards">'+html.slice(p*4,p*4+4).join('')+'</div>'+(n>1?'<div class="sn-pages">'+btn(prefix+':'+((p+n-1)%n),'Previous','‹')+'<span>'+(p+1)+' / '+n+'</span>'+btn(prefix+':'+((p+1)%n),'More','›')+'</div>':'');
};
export async function room<T>(host:HTMLElement,api:RealApi,id:string,fresh:()=>T,valid:(v:unknown)=>boolean){
  const dir='room/'+id+'/';
  const info=await (await fetch(dir+'info.json')).json();
  const initial=api.read();if(initial!=null&&!valid(initial))throw Error('Save needs recovery');
  let s:T=initial??fresh(),busy=false,closed=false,fault=false;
  const root=document.createElement('section');root.className='sn';root.dataset.room=id;host.replaceChildren(root);
  const pic=(k:string,color:string|string[]='')=>{
    const a=info.sizes[k],size=Array.isArray(a)?a:[100,100],w=size.at(-2)||100,h=size.at(-1)||100;const [main,shade,light]=typeof color==='string'?[color,color,color]:color;
    return '<svg aria-hidden="true" viewBox="0 0 '+w+' '+h+'" style="'+(color?'--room-main:'+main+';--room-light:'+light+';--room-shade:'+shade:'')+'"><use width="'+w+'" height="'+h+'" href="'+dir+'art.svg#'+k.replaceAll('/','-')+'"/></svg>';
  };
  const plate=(key:string)=>'<img class="sn-plate" draggable="false" alt="" src="'+dir+key+'.webp">';
  let draw=(_:T)=>'',action=(_id:string,_b:T,_p:Hit)=>{},drag:{id:string;el:HTMLElement;x:number;y:number;time:number;distance:number;ghost?:HTMLElement}|null=null;
  const render=()=>{
    if(closed)return;
    const focus=(document.activeElement as HTMLElement)?.dataset?.do;
    root.innerHTML='<header>'+btn('home','Home','⌂')+btn('menu','Room menu','☰')+'<b aria-label="Play coins">★ '+api.coins()+'</b>'+btn('mute',api.muted()?'Sound on':'Sound off',api.muted()?'♫ ×':'♫')+'</header>'+draw(s)+(fault?'<div role="alert" class="sn-warn">Changes were not saved. '+btn('retry','Try again')+'</div>':'');
    if(focus)(root.querySelector<HTMLButtonElement>('[data-do="'+CSS.escape(focus)+'"]')||root.querySelector<HTMLButtonElement>('.sn-tools button,.sn-menu button'))?.focus({preventScroll:true});
  };
  const save=async (b:T,sound:string,award?:Award)=>{
    if(closed||busy)return false;
    busy=true;root.dataset.saving='true';let ok=false;
    try{ok=valid(b)&&await api.save(b,award);}catch{ok=false;}
    busy=false;delete root.dataset.saving;fault=!ok;
    if(ok){s=b;if(!closed&&sound)api.sound(sound);}
    render();return ok;
  };
  const el=(e:Event)=>(e.target as Element)?.closest<HTMLElement>('[data-do]');
  const hit=(x:number,y:number):Hit=>{
    const r=(root.querySelector('.sn-stage')||root).getBoundingClientRect();
    return {x:100*(x-r.left)/r.width,y:100*(y-r.top)/r.height,drag:false,distance:0,hold:0,target:''};
  };
  function dispatch(k:string,p:Hit){
    if(closed)return;
    if(k==='home'){api.home();return;}
    if(busy)return;
    if(k==='mute'){api.toggleMute();render();return;}
    if(k==='retry'){fault=false;render();return;}
    if(!fault)action(k,structuredClone(s),p);
  }
  root.onpointerdown=e=>{
    const a=el(e);if(!a||!e.isPrimary||busy||!a.classList.contains('sn-touch'))return;
    a.setPointerCapture(e.pointerId);drag={id:a.dataset.do!,el:a,x:e.clientX,y:e.clientY,time:performance.now(),distance:0};
  };
  root.onpointermove=e=>{
    if(!drag||!e.isPrimary)return;
    drag.distance+=Math.hypot(e.clientX-drag.x,e.clientY-drag.y);drag.x=e.clientX;drag.y=e.clientY;
    if(drag.distance<9)return;
    if(!drag.ghost){
      const g=document.createElement('div');g.className='sn-ghost';g.innerHTML=drag.el.innerHTML;root.append(g);drag.ghost=g;
    }
    drag.ghost.style.left=e.clientX+'px';drag.ghost.style.top=e.clientY+'px';
  };
  root.onpointercancel=()=>{drag?.ghost?.remove();drag=null;};
  root.onpointerup=e=>{
    if(!drag||!e.isPrimary)return;
    const d=drag;d.ghost?.remove();drag=null;
    const p=hit(e.clientX,e.clientY);p.hold=performance.now()-d.time;p.distance=d.distance;p.drag=d.distance>=9;
    p.target=document.elementFromPoint(e.clientX,e.clientY)?.closest<HTMLElement>('[data-do]')?.dataset.do||'';
    dispatch(d.id,p);
  };
  root.onclick=e=>{
    const a=el(e);if(!a||(e.detail&&a.classList.contains('sn-touch')))return;
    // Mouse/touch can target any point on the board. Keyboard activation
    // has no pointer coordinates, so use the control centre only then.
    const box=a.getBoundingClientRect();
    dispatch(a.dataset.do!,e.detail?hit(e.clientX,e.clientY):hit(box.x+box.width/2,box.y+box.height/2));
  };
  const off=api.onChange(data=>{if(!busy&&valid(data)){s=data;render();}});
  return {info,root,pic,plate,save,render,state:()=>s,idle:()=>!busy&&!fault&&!drag&&!closed,
    start(view:typeof draw,act:typeof action){draw=view;action=act;render();return ()=>{closed=true;off();root.remove();};}};
}
