import {validPool,type Pool} from './bakery-physics';
// Native rules: BakeryOrder, BakeryModel, BakeryFind and Coins.reward(stars:).
export const kinds = ['cake','cupcake','bungeoppang'] as const;
export type Kind = typeof kinds[number];
export const guests = ['bear','bunny','kitty','puppy','panda','fox','piggy','frog'];
export const ingredients = ['flour','sugar','eggs','milk','butter'];
export const flavors = ['vanilla','chocolate','strawberry','blueberry','banana','mint chip','orange','grape','bubblegum','red velvet','pistachio','cookies and cream'];
export const flavorArt = 'flower chocolate strawberry blueberry banana mint orange grapes pearl heart kiwi cookie'.split(' ');
export const batter = 'FFF0C8 9B6146 FFA8C0 9DB8F5 FFE27A A8E8CF FFB26B CDB4FF 9FD8F7 E8607A C8E09A F3F0EC'.split(' ');
export const icing = 'FFFFFF FDF5E4 F6C6C1 E2857E C9D0EE 8E9ED6 DCEEFB 74B3E0 8EC7BA F4CF65 F3B397 8A5A44'.split(' ');
export const liners = 'F3B397 74B3E0 F4CF65 8EC7BA 8E9ED6 F2A45A E2857E 4E8EC0 8CB88E FDF8EE'.split(' ');
export const candy = 'E2857E F6C6C1 C2655E F2A45A F4CF65 8EC7BA 8CB88E 74B3E0 4E8EC0 8E9ED6 6B7BB5 FDF8EE'.split(' ');
export const colors = ['white','cream','blush','coral','lilac','violet','sky','blue','mint','honey','peach','cocoa'];
export const fillings = ['red bean','custard','strawberry','sweet potato','chocolate','matcha'];
export const fillingColor = '7A2E3B FFE07A E2857E F5B942 6B3E2E 8FD18B'.split(' ');
export const styles = ['swirl','cloud','dome'];
export const trays = [
  'strawberry cherry cherries blueberry raspberry banana kiwi orange grapes mint',
  'heart star gumdrop gummy lollipop cane worm pearl mochi',
  'macaron donut marshmallow cream cookie wafer chocolate chocheart chip',
  'candle crown horn butterfly flower bow rainbow cloud sparkle',
  'sprinkle nonpareil confheart confstar curl'
].map(s=>s.split(' '));
export const wishes = 'strawberry cherry heart star banana blueberry flower macaron donut candle crown butterfly cookie kiwi orange rainbow'.split(' ');
export const finds = ['firstBake','cakeArtist','cupcakeStar','bungeoppang','koreanStrawberryCake','fiveStarBaker'];
export const phases = ['counter','mix','bake','frost','decorate','ready','happy'] as const;
export type Stage = typeof phases[number];
export interface Order {kind:Kind; flavor:number; color:number; top:string; guest:number}
export interface Point {x:number; y:number}
export interface Drop extends Point {id:string; name:string; color:number; rot:number; scale:number}
export interface Treat {
  kind:Kind; flavor:number; shape:number; color:number; style:number; crown:boolean;
  rings:number; strokes:Point[][]; spread:boolean; drops:Drop[];
}
export interface Bakery {
  version:1; id:string; order:Order; stage:Stage; t:Treat; added:string[];
  pours:Record<string,number>; eggs:number; pool?:Pool; mixed:number; pour:number; heat:number; baking:boolean;
  parked:boolean; replay:boolean; hearts:number; finds:string[];
  served:{id:string; t:Treat; stars:number}[];
  tray:number; tint:number; selected:string; history:Drop[][];
}
export const blank = (kind:Kind):Treat => ({
  kind,flavor:-1,shape:-1,color:-1,style:0,crown:false,rings:0,strokes:[],spread:false,drops:[]
});
export function fresh(last?:Bakery):Bakery {
  const rand=(max:number)=>Math.floor(Math.random()*max);
  const order:Order=last?{guest:(last.order.guest+1+rand(7))%8,kind:kinds[rand(3)],
    flavor:rand(12),color:2+rand(10),top:wishes[rand(wishes.length)]}:
    {guest:0,kind:'cake',flavor:10,color:8,top:'flower'};
  return {version:1,id:crypto.randomUUID(),order,stage:'counter',t:blank(order.kind),added:[],eggs:0,
    pours:{},mixed:0,pour:0,heat:0,baking:false,parked:false,replay:false,hearts:last?.hearts??0,
    finds:last?.finds??[],served:last?.served??[],tray:0,tint:-1,selected:'strawberry',history:[]};
}
export const matches = (o:Order,t:Treat)=>[o.kind===t.kind,o.flavor===t.flavor,
  o.color===t.color && (t.kind!=='cupcake'||t.rings>0),t.drops.some(d=>d.name===o.top)];
export function stars(s:Bakery) {
  const n=matches(s.order,s.t).filter(Boolean).length;
  return n===4?3:n>=2?2:1;
}
export function serve(s:Bakery) {
  if(s.stage!=='ready') return;
  s.stage='happy';
  if(s.replay || s.served.some(x=>x.id===s.id)) return;
  const n=stars(s);
  s.hearts+=n;
  s.served=[{id:s.id,t:structuredClone(s.t),stars:n},...s.served];
  const found = new Set(s.finds);
  found.add('firstBake');
  found.add(s.t.kind==='cake'?'cakeArtist':s.t.kind==='cupcake'?'cupcakeStar':'bungeoppang');
  if(s.t.kind==='cake'&&(s.t.crown||s.t.drops.some(d=>d.name==='strawberry'))) found.add('koreanStrawberryCake');
  if(n===3||s.served.length>=5) found.add('fiveStarBaker');
  s.finds=[...found];
  return {id:s.id,amount:2+n};
}
export const topY=(t:Treat)=> t.kind==='cake'?[400,300,216][Math.max(0,t.shape-1)]:t.kind==='bungeoppang'?328:
  [[339,290,216],[332,282,202],[354,326,254]][t.style][Math.max(0,t.rings-1)];
export function picture(o:Order):Treat {
  const t={...blank(o.kind),shape:o.kind==='cake'?1+o.flavor%2:o.kind==='cupcake'?(o.flavor+3)%10:o.flavor%6,
    color:o.color,flavor:o.flavor,style:o.flavor%3,rings:3,spread:true,crown:o.kind==='cake'&&o.top==='strawberry'};
  const drop={id:'wish',name:o.top,x:300,y:topY(t)-19,scale:1.24,rot:0,color:0};
  return {...t,drops:[drop]};
}
export const shapeCount = (k:Kind)=>k==='cake'?3:k==='cupcake'?10:6;
export const ready = (s:Bakery)=>s.stage==='mix'?s.mixed>=1:s.stage==='bake'?s.heat>=3:
  s.stage==='frost'?(s.t.kind==='cupcake'?s.t.rings>0:s.t.spread):s.stage==='decorate';
export function remember(s:Bakery) {
  s.history=[...s.history.slice(-14),structuredClone(s.t.drops)];
}
export function place(s:Bakery,name:string,point?:Point,count?:number) {
  const t=s.t, bits=trays[4].includes(name);
  const n=Math.min(count??(bits?(point?10:20):1),220-t.drops.length);
  if(!trays.flat().includes(name)||n<=0)return;
  remember(s); s.selected=name;
  const j=t.drops.filter(d=>!trays[4].includes(d.name)).length;
  const x=point?.x??300+[0,-65,65,-110,110][j%5], y=point?.y??(topY(t)+(bits?32:-15)+Math.floor(j/5)%4*27);
  for(let i=0;i<n;i++) {
    const a=Math.random()*Math.PI*2, radius=bits?Math.sqrt(Math.random())*(point?44:89):0;
    const span=t.kind==='cake'&&y<300?94:t.kind==='cupcake'?130:159;
    t.drops.push({id:crypto.randomUUID(),name,color:s.tint<0?Math.floor(Math.random()*12):s.tint,
      x:Math.max(300-span,Math.min(300+span,x+Math.cos(a)*radius)),y:Math.min(t.kind==='bungeoppang'?456:504,Math.max(topY(t)-42,y+Math.sin(a)*radius)),
      rot:bits?Math.random()*360:['candle','cane','lollipop','horn','crown','wafer'].includes(name)?0:Math.random()*22-11,scale:bits?0.86:1});
  }
}

// Strictly validate nested arrays and indexes before they reach sprite URLs or the purse.
const int=(x:number,a:number,b:number)=>Number.isInteger(x)&&x>=a&&x<=b;
const unit=(v:number,max=1)=>Number.isFinite(v)&&v>=0&&v<=max;
const uid=(x:string)=>typeof x==='string'&&/^[0-9a-f-]{36}$/.test(x);
const point=(p:Point)=>!!p&&unit(p.x,600)&&unit(p.y,600);
const list=(xs:any,n:number,fn:(x:any)=>boolean)=>Array.isArray(xs)&&xs.length<=n&&xs.every(fn);
const checkDrops=(a:Drop[])=>list(a,220,(d:Drop)=>point(d)&&uid(d.id)&&trays.some(r=>r.includes(d.name))&&
  int(d.color,0,11)&&unit(d.scale,3)&&Number.isFinite(d.rot)&&Math.abs(d.rot)<=360);
const checkTreat=(t:Treat)=>!!t&&kinds.includes(t.kind)&&int(t.flavor,-1,11)&&int(t.color,-1,11)&&
  int(t.shape,-1,shapeCount(t.kind)-(t.kind==='cake'?0:1))&&t.shape!==(t.kind==='cake'?0:-2)&&
  int(t.style,0,2)&&int(t.rings,0,3)&&typeof t.crown==='boolean'&&typeof t.spread==='boolean'&&
  list(t.strokes,1200,a=>list(a,1200,point))&&checkDrops(t.drops);
export function validBakery(value:unknown):boolean {
  const s=value as Bakery,o=s?.order;
  if(!o||!uid(s.id)||s.version!==1||!phases.includes(s.stage)||!kinds.includes(o.kind)||
    !int(o.guest,0,7)||!int(o.flavor,0,11)||!int(o.color,0,11)||!wishes.includes(o.top)||!checkTreat(s.t))return false;
  if(s.pool!==undefined&&!validPool(s.pool))return false;
  if(!s.pours||typeof s.pours!=='object'||Array.isArray(s.pours)||Object.entries(s.pours).some(([key,n])=>!ingredients.includes(key)||!unit(n)))return false;
  if(!list(s.added,5,x=>ingredients.includes(x))||new Set(s.added).size!==s.added.length||
    !int(s.eggs,0,4)||!unit(s.mixed)||!unit(s.pour,2.4)||!unit(s.heat,3)||
    ![s.baking,s.parked,s.replay].every(x=>typeof x==='boolean')||!int(s.hearts,0,Number.MAX_SAFE_INTEGER)||
    !list(s.finds,6,x=>finds.includes(x))||!list(s.served,Number.MAX_SAFE_INTEGER,x=>!!x&&uid(x.id)&&checkTreat(x.t)&&int(x.stars,1,3))||
    !int(s.tray,0,4)||!int(s.tint,-1,11)||!trays.some(t=>t.includes(s.selected))||!list(s.history,15,checkDrops))return false;
  if(s.parked&&!['mix','bake','frost','decorate'].includes(s.stage))return false;
  if(s.replay)return s.served.some(x=>JSON.stringify(x.t)===JSON.stringify(s.t))&& ['ready','happy'].includes(s.stage)&&s.t.flavor>=0&&s.t.shape>=0&&s.t.color>=0;
  if(s.mixed>0&&(s.t.flavor<0||s.added.length!==5))return false;
  if(phases.indexOf(s.stage)>=2&&s.mixed<1)return false;
  if(phases.indexOf(s.stage)>=3&&(s.t.shape<0||s.heat<3))return false;
  if(phases.indexOf(s.stage)>=4&&(s.t.color<0||!(s.t.kind==='cupcake'?s.t.rings>0:s.t.spread)))return false;
  return !s.baking||(s.stage==='bake'&&s.pour===2.4&&s.heat<3);
}
