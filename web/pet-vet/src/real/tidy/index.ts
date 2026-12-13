import type {RealApi} from '../api';
import {room,btn,pos,page,int,uuid,uid,clamp,words} from '../sunlit';
import {levels,rooms,sizes,small,palette,type Slot} from './levels';
import './style.css';

type Mode='classic'|'shuffle'|'unpacking';
type Place={i:number;x:number;y:number;zone:string};
type Board={id:string;mode:Mode;n:number;slots:Slot[];done:number[];places:Place[];won:boolean;box:number;lit:boolean};
type State={version:1;mode:Mode|null;active:string;boards:Record<string,Board>;finds:string[];count:number};
const modes:Mode[]=['classic','shuffle','unpacking'];
const fresh=():State=>({version:1,mode:null,active:'',boards:{},finds:[],count:0});
const names=['firstRoom','kitchenWhiz','cozyCloset','toyMaster','colorSorter','tidyChampion'];
const boardKey=(m:Mode,i:number)=>m+':'+i;
function boardOK(key:string,b:Board){
  if(!b||!uuid(b.id)||!modes.includes(b.mode)||!int(b.n,0,b.mode==='unpacking'?5:23)||key!==boardKey(b.mode,b.n)||
     !Array.isArray(b.done)||!Array.isArray(b.slots)||!Array.isArray(b.places)||typeof b.won!=='boolean'||typeof b.lit!=='boolean'||!int(b.box,0,4))return false;
  const unpack=b.mode==='unpacking',count=unpack?rooms[b.n].items.length:b.slots.length;
  return (unpack?b.slots.length===0:int(count,1,20))&&b.slots.every(p=>p&&Object.hasOwn(sizes,p.k)&&int(p.c,0,11)&&p.x>=0&&p.x<=760&&p.y>=0&&p.y<=500&&Number.isFinite(p.r))&&
    b.done.every(i=>int(i,0,count-1))&&new Set(b.done).size===b.done.length&&
    b.places.every(p=>p&&int(p.i,0,count-1)&&Number.isFinite(p.x)&&p.x>=0&&p.x<=1024&&Number.isFinite(p.y)&&p.y>=0&&p.y<=834&&typeof p.zone==='string')&&
    new Set(b.places.map(p=>p.i)).size===b.places.length&&(unpack?b.done.length===0:b.places.length===0)&&b.won===((unpack?b.places:b.done).length===count);
}
export function valid(value:unknown):boolean{
  const s=value as State;
  return !!s&&s.version===1&&(s.mode===null||modes.includes(s.mode))&&int(s.count,0,10000000)&&Array.isArray(s.finds)&&s.finds.every(v=>names.includes(v))&&
    !!s.boards&&typeof s.boards==='object'&&!Array.isArray(s.boards)&&Object.entries(s.boards).every(([k,b])=>boardOK(k,b))&&
    (s.active===''||Object.hasOwn(s.boards,s.active)&&s.boards[s.active].mode===s.mode);
}
function make(mode:Mode,n:number):Board{
  let slots=mode==='unpacking'?[]:structuredClone(levels[n].slots);
  if(mode==='shuffle'){
    const template=levels.find((l,i)=>i>=12&&l.scene===levels[n].scene)!;
    slots=structuredClone(template.slots);
    const minimum=Math.min(slots.length,Math.max(4,Math.ceil(slots.length*2/3)));
    const target=minimum+Math.floor(Math.random()*(slots.length-minimum+1));
    while(slots.length>target){
      const choices=slots.filter(s=>!s.stack||!slots.some(p=>p.stack===s.stack&&p.y<s.y));
      slots.splice(slots.indexOf(choices[Math.floor(Math.random()*choices.length)]),1);
    }
    const colors=[0,1,2,3,4,5,6,7];
    for(let i=colors.length-1;i>0;i--){const j=Math.floor(Math.random()*(i+1));[colors[i],colors[j]]=[colors[j],colors[i]];}
    for(const slot of slots)if(slot.strict)slot.c=colors[slot.c%8];
    for(let i=slots.length-1;i>0;i--){const j=Math.floor(Math.random()*(i+1));[slots[i],slots[j]]=[slots[j],slots[i]];}
  }
  return {id:uid(),mode,n,slots,done:[],places:[],won:false,box:0,lit:false};
}
function open(b:Board,i:number){
  const v=b.slots[i];return !!v&&!b.done.includes(i)&&(!v.stack||!b.slots.some((x,j)=>x.stack===v.stack&&x.y>v.y&&!b.done.includes(j)));
}
type Zone={id:string;kind:string;rect:number[];restY:number};
const allowed=(k:string)=>['artPoster','familyPhoto','frame'].includes(k)?['wall','shelf','desk']:
  k==='fairyLights'?['wall','shelf']:['shoe','slippers'].includes(k)?['floor']:
  k==='riceCooker'?['desk','shelf','floor']:'jewelCompact alarmClock flowerVase teapot kettle plate bowl mug jar jam musicBox'.split(' ').includes(k)?['shelf','desk']:['shelf','desk','bed','floor'];
const coords=(x:number,y:number,w:number,h:number,u=false)=>pos(x*100/(u?1024:760),y*100/(u?834:500),w*100/(u?1024:760),h*100/(u?834:500));
export async function mount(host:HTMLElement,api:RealApi){
  const r=await room(host,api,'tidy',fresh,valid),{pic,plate,info}=r;
  let p=0,selected=-1,hint='';
  const art=(k:string,c:number)=>pic(k,palette[c]);
  const pieces=(b:Board)=>rooms[b.n].items;
  const zones=(b:Board):Zone[]=>info.rooms[rooms[b.n].id];
  const surface=(b:Board,i:number)=>zones(b).filter(z=>allowed(pieces(b)[i].k).includes(z.kind));
  function classic(b:Board){
    const scene=levels[b.n].scene;
    const available=b.slots.map((_,i)=>i).filter(i=>open(b,i));
    const slots=b.slots.map(({x,y,k,c,r:angle},i)=>{
      const [w,h]=sizes[k],style=coords(x,y,w,h)+'transform:translate(-50%,-50%) rotate('+angle+'rad);';
      if(b.done.includes(i))return '<div class="sn-float" style="'+style+'"><div class="sn-land">'+art(k,c)+'</div></div>';
      if(!open(b,i))return '';
      return '<div class="sn-float td-slot '+(selected===i?'td-hot':'')+'" style="'+style+'">'+art(k,c)+'</div>';
    }).join('');
    const cards=available.map(i=>btn('pick:'+i,'Pick '+words(b.slots[i].k)+' '+(i+1),art(b.slots[i].k,b.slots[i].c),'sn-touch '+(selected===i?'sn-on':'')));
    return '<main class="sn-stage">'+plate(scene)+slots+(info.fronts.includes(scene+'-front')?plate(scene+'-front'):'')+
      btn('spot','Put it in the matching space',' ','sn-float td-board',pos(50,50,100,100))+'</main><aside class="sn-tools">'+
      '<div class="sn-note" role="status">'+(hint||'Find a match')+' · '+b.done.length+' / '+b.slots.length+'</div>'+
      (b.won?finished(b):page(cards,p)+(selected>=0?btn('assist','Place it for me','✓'):(b.done.length?btn('undo','Undo','↶'):'')))+'</aside>';
  }
  const finished=(b:Board)=>'<div class="sn-note">★ Tidy!</div><div class="sn-row">'+btn('levels','Choose another room','☰')+
    (b.mode!=='unpacking'?btn('again','Play again','↻'):'')+btn('next','Next room','➜')+'</div>';
  function unpack(b:Board){
    const items=pieces(b),list=items.map((v,i)=>({...v,i})).filter(v=>!b.places.some(q=>q.i===v.i));
    const boxes=[...new Set(list.map(x=>x.box))],box=boxes.includes(b.box)?b.box:boxes[0];
    const zonesShown=selected<0?[]:surface(b,selected);
    const active=zonesShown.map(v=>{const [x,y,w,h]=v.rect;return '<div class="td-zone sn-float" style="'+coords(x+w/2,y+h/2,w,h,true)+'"></div>';}).join('');
    const placed=b.places.map(({i,x,y})=>{
      const {k,c}=items[i],[w,h]=small[k];
      return btn('move:'+i,'Move '+words(k),art(k,c),'sn-float sn-touch '+(i===selected?'td-hot':''),coords(x,y,w,h,true));
    }).join('');
    const cards=list.filter(t=>t.box===box).map(({k,c,i})=>btn('pick:'+i,'Unpack '+words(k),art(k,c),'sn-touch '+(selected===i?'sn-on':'')));
    return '<main class="sn-stage td-room '+(b.lit?'td-lit':'')+'">'+plate(rooms[b.n].id)+active+
      btn('spot','Place on a surface',' ','sn-float td-board',pos(50,50,100,100))+placed+'</main><aside class="sn-tools">'+
      '<div role="status" class="sn-note">'+(hint||words(rooms[b.n].id))+' · '+b.places.length+' / '+items.length+'</div>'+
      (selected>=0?'<div class="sn-row">'+btn('assist','Find a free surface','✓')+btn('cancel','Keep in box','↶')+'</div>':'')+
      (b.won?finished(b):'<div class="sn-row">'+boxes.map(n=>btn('box:'+n,'Box '+(n+1),'▣ '+(n+1),n===box?'sn-on':'')).join('')+'</div>'+page(cards,p))+
      (b.places.some(v=>['fairyLights','deskLamp'].includes(items[v.i].k))?btn('light','Toggle lamp','☀'):'')+'</aside>';
  }
  function draw(s:State){
    if(!s.mode)return plate('bedroom')+'<main class="sn-menu"><strong>Tidy up</strong><div class="sn-cards">'+modes.map((m,i)=>btn(m,words(m),pic(['teddy','crayon','plushBunny'][i])+'<span>'+['Classic','Shuffle','Unpacking'][i]+'</span>')).join('')+'</div></main>';
    if(!s.active){
      const rows=s.mode==='unpacking'?rooms:levels;
      return plate('artNook')+'<main class="sn-menu"><strong>'+words(s.mode)+'</strong>'+page(rows.map((v,i)=>btn('level:'+i,words(v.id),plate('scene' in v?v.scene:v.id)+'<span>'+(s.boards[boardKey(s.mode!,i)]?.won?'★ ':'')+words(v.id)+'</span>')),p)+'</main>';
    }
    const b=s.boards[s.active];return s.mode==='unpacking'?unpack(b):classic(b);
  }
  return r.start(draw,(key,s,hit)=>{
    const [action,arg]=key.split(':'),n=Number(arg);
    const remember=(sound='click')=>{selected=-1;p=0;hint='';void r.save(s,sound);};
    if(action==='page'){p=n;r.render();return;}
    if(key==='menu'||key==='levels'||modes.includes(key as Mode)){
      s.active='';s.mode=key==='menu'?null:key==='levels'?s.mode:key as Mode;remember();return;
    }
    if(!s.mode)return;
    if(action==='level'||key==='next'){
      const index=action==='level'?n:(s.boards[s.active].n+1)%(s.mode==='unpacking'?6:24);
      s.active=boardKey(s.mode,index);s.boards[s.active]??=make(s.mode,index);remember('whoosh');return;
    }
    const b=s.boards[s.active],u=b.mode==='unpacking';
    if(key==='again'&&b.won&&!u){s.boards[s.active]=make(b.mode,b.n);remember();return;}
    if(action==='box'){b.box=n;remember('pop');return;}
    if(key==='light'){b.lit=!b.lit;remember('tink');return;}
    if(key==='undo'&&!b.won){b.done.pop();remember();return;}
    if(key==='cancel'){selected=-1;r.render();return;}
    if(action==='pick'||action==='move'){
      if(!u&&!open(b,n))return;
      selected=n;hint=u?'Choose a resting spot':'Tap its matching outline';
      if(!hit.drag){api.sound('pickup');r.render();return;}
    }
    if(selected<0)return;
    const assist=key==='assist',x=hit.x*(u?10.24:7.6),y=hit.y*(u?8.34:5);
    if(u){
      const item=pieces(b)[selected],options=surface(b,selected);
      const [w,h]=small[item.k];
      let chosen:Place|undefined;
      for(const z of options){
        const [l,t,W,H]=z.rect;
        if(!assist&&(x<l-28||x>l+W+28||y<t-28||y>t+H+28))continue;
        const base=assist?l+w/2:clamp(x,l+w/2,l+W-w/2);
        for(let j=0;j<=W/5&&!chosen;j++){
          const xx=base+Math.ceil(j/2)*(j%2?1:-1)*10,yy=z.kind==='wall'?clamp(assist?t+H/2:y,t+h/2,t+H-h/2):z.restY-h/2;
          if(xx<l+w/2||xx>l+W-w/2)continue;
          if(b.places.some(q=>{const [a,c]=small[pieces(b)[q.i].k];return q.i!==selected&&Math.abs(q.x-xx)<(a+w)/2&&Math.abs(q.y-yy)<(c+h)/2;}))continue;
          chosen={i:selected,x:xx,y:yy,zone:z.id};
        }
        if(chosen)break;
      }
      if(!chosen){api.sound('boop');hint='Try another open spot';r.render();return;}
      b.places=b.places.filter(q=>q.i!==selected);b.places.push(chosen);
    }else{
      const want=b.slots[selected],candidates=b.slots.map((v,i)=>({v,i,d:Math.hypot(x-v.x,y-v.y)})).filter(({v,i})=>open(b,i)&&v.k===want.k&&(!v.strict||v.c===want.c)).sort((a,b)=>a.d-b.d);
      const i=assist?selected:candidates[0]?.i;
      if(i===undefined||!assist&&candidates[0].d>80){hint='Try the outlined space';api.sound('boop');r.render();return;}
      if(i!==selected)[b.slots[selected].c,b.slots[i].c]=[b.slots[i].c,b.slots[selected].c];
      b.done.push(i);
    }
    const won=!b.won&&(u?b.places.length===pieces(b).length:b.done.length===b.slots.length);
    if(won){
      b.won=true;s.count++;
      const add=(v:string)=>{if(!s.finds.includes(v))s.finds.push(v);};add('firstRoom');
      if(!u){const scene=levels[b.n].scene;
        if(['fridge','cupboard','drawer','pantry','crate'].includes(scene))add('kitchenWhiz');
        if(['closet','socks','bathroom','backpack'].includes(scene))add('cozyCloset');
        if(['toys','bookshelf'].includes(scene))add('toyMaster');
        if(b.slots.some(v=>v.strict))add('colorSorter');
      }
      if(s.count>=6)add('tidyChampion');
    }
    selected=-1;p=0;hint='';void r.save(s,won?'chime':'plunk',won?{id:b.id,amount:u?5:4}:undefined);
  });
}
