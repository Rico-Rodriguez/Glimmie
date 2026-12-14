export const shapes=['round','heart','star','kitty'];
export const sauces=['tomato','garlicWhite','goguma'];
export const cheeses=['mozzarella','cornCheese'];
export const toppings=['pepperoni','mushroom','olive','pepper','pineapple','basil','tomato','ham','goguma','cornCheese'];
export const guests=['bunny','kitty','bear','puppy','panda','fox','piggy','frog'];
const badges=['firstPizza','doughTosser','woodFiredChef','cheesePull','threeStarPizzaiolo','masterChef'];
export type Dab={x:number;y:number;item:string;kind:'sauce'|'cheese'|'top';continued?:true};
export type Pizza={id:string;count:number;stage:'dough'|'prep'|'bake'|'slice';shape:string;roll:number;
  wants:string[];dabs:Dab[];heat:number;cuts:number[];served:number[];stars:number;finds:string[]};
export function fresh(count=0,finds:string[]=[]):Pizza{
  const first=count===0?0:Math.floor(Math.random()*toppings.length);
  const wants=[toppings[first]];
  if(count%2)wants.push(toppings[(first+1+Math.floor(Math.random()*9))%10]);
  return {id:crypto.randomUUID(),count,finds,stage:'dough',shape:'round',roll:0,wants,dabs:[],heat:0,cuts:[],served:[],stars:0};
}
const int=(v:unknown,n:number)=>typeof v==='number'&&Number.isSafeInteger(v)&&v>=0&&v<=n;
const uniq=(v:any)=>Array.isArray(v)&&new Set(v).size===v.length;
export function valid(data:unknown){
  const s=data as Pizza;
  return !!s&&typeof s.id==='string'&&/^[a-f0-9-]{36}$/.test(s.id)&&int(s.count,1e8)&&
    ['dough','prep','bake','slice'].includes(s.stage)&&shapes.includes(s.shape)&&int(s.roll,3)&&int(s.heat,4)&&
    uniq(s.wants)&&s.wants.length>0&&s.wants.length<=2&&s.wants.every(t=>toppings.includes(t))&&
    Array.isArray(s.dabs)&&s.dabs.length<=300&&s.dabs.every(d=>!!d&&(d.continued===undefined||d.continued===true)&&Number.isFinite(d.x)&&Number.isFinite(d.y)&&Math.hypot(d.x,d.y)<=220&&
      (d.kind==='top'?toppings.includes(d.item):d.kind==='cheese'?cheeses.includes(d.item):d.kind==='sauce'&&sauces.includes(d.item)))&&
    uniq(s.finds)&&s.finds.every(f=>badges.includes(f))&&int(s.stars,3)&&uniq(s.cuts)&&s.cuts.length<=6&&
    s.cuts.every((v,i)=>int(v,179)&&(!i||s.cuts[i-1]<v))&&uniq(s.served)&&s.served.every(v=>int(v,s.cuts.length*2-1))&&
    Boolean(s.stars)===Boolean(s.served.length)&&(!s.served.length||s.stage==='slice')&&(s.stage==='dough'||s.roll===3);
}
export function has(s:Pizza,item:string){
  return s.dabs.filter(d=>d.kind==='top'&&d.item===item).length>=2||
    (item==='goguma'||item==='cornCheese')&&s.dabs.filter(d=>d.kind!=='top'&&d.item===item).length>=4;
}
export function rating(s:Pizza){
  const n=s.wants.filter(t=>has(s,t)).length;
  return n===s.wants.length?3:n?2:1;
}
export function find(s:Pizza,id:string){if(!s.finds.includes(id))s.finds.push(id);}
export function cut(s:Pizza,angle:number){
  if(s.served.length||s.cuts.length>=6)return;
  const v=(Math.round(angle)%180+180)%180;
  if(s.cuts.every(x=>Math.abs(x-v)>=12&&Math.abs(x-v)<=168))s.cuts.push(v);
  s.cuts.sort((a,b)=>a-b);
}
export function sectors(s:Pizza){
  const a=[...s.cuts,...s.cuts.map(n=>n+180)];
  return a.map((start,i)=>({start,end:a[i+1]??a[0]+360}));
}
