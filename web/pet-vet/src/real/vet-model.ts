// Patient-space rules ported from PetVetModel.swift. Rub amounts are design points;
// holds are seconds of contact, never deadlines. A semantic assist completes one step.
export const patients=['puppy','kitty','bunny','piglet','panda','fox','hamster','lamb','bear','duckling','frog','mouse','koala','penguin','unicorn','fawn'];
export const tools=['thermometer','stethoscope','syrup','tissue','icepack','toothbrush','cream','tweezers',
  'sponge','shower','towel','comb','brush','swab','bandage','wrap','treat','bow','spray','feather'];
export const finds=['firstHeal','sparkleBath','gentleDoctor','sweetTooth','tummyHero','bowStylist','clinicStar','superVet'];
export type Step={tool:string;rub?:number;hold?:number;target?:string};
const rub=(tool:string,rub:number,target?:string)=>({tool,rub,target});
const hold=(tool:string,hold:number,target?:string)=>({tool,hold,target});
const tap=(tool:string,target?:string)=>({tool,target});
const recipe=(icon:string,min:number,max:number,places:string,...steps:Step[])=>({icon,min,max,places:places.split(' '),steps});
export const ailments={
  mud:recipe('mud',3,4,'headL headR forehead sideL sideR pawL pawR lowL lowR footL footR chest',rub('sponge',240),hold('shower',.85)),
  thorns:recipe('thorn',2,3,'pawL pawR footL footR lowL lowR',tap('tweezers')),
  scrape:recipe('scrape',1,2,'headL headR sideL sideR pawL pawR lowL lowR',rub('swab',150),tap('bandage')),
  cold:recipe('drip',1,1,'nose',hold('thermometer',1.5,'mouth'),tap('syrup','mouth'),rub('tissue',140,'nose')),
  toothache:recipe('swelling',1,1,'cheekR cheekL',hold('icepack',1.3),rub('toothbrush',220,'mouth')),
  fleas:recipe('bug',3,5,'headL headR forehead sideL sideR chest lowL lowR',rub('comb',80)),
  rash:recipe('rash',2,3,'chest sideL sideR headL headR lowL lowR',rub('cream',120)),
  tummy:recipe('swirl',1,1,'tummy',hold('stethoscope',1.6),tap('syrup','mouth')),
  sprain:recipe('bump',1,1,'footL footR pawL pawR',hold('icepack',1.2),tap('wrap')),
  leaves:recipe('leaf',2,4,'forehead headL headR sideL sideR lowL lowR',rub('brush',100))
};
type Kind=keyof typeof ailments;
export type Spot={kind:Kind;anchor:string;stage:number;progress:number;wipe:number};
export type Sticker={prop:string;x:number;y:number;rotation:number};
export type Visit={id:string;spots:Spot[];stickers:Sticker[];peeled?:Sticker};
export type Clinic={
  active:string|null;last:string|null;visits:Record<string,Visit>;healed:Record<string,number>;
  cards:Record<string,Sticker[]>;finds:string[];bow:number;page:number;picked:string|null;
  archive:{animal:string;visit:Visit}[];
};
export const next=(spot:Spot):Step|undefined=>ailments[spot.kind].steps[spot.stage];
export const complete=(v:Visit)=>v.spots.length>0&&v.spots.every(s=>!next(s));
export const target=(s:Spot)=>next(s)?.target??s.anchor;
const kinds=Object.keys(ailments) as Kind[];
function shuffled<T>(list:T[]){
  const copy=[...list];
  for(let i=copy.length-1;i>0;i--){const j=Math.floor(Math.random()*(i+1));[copy[i],copy[j]]=[copy[j],copy[i]];}
  return copy;
}
const create=(kind:Kind,anchor:string):Spot=>({kind,anchor,stage:0,progress:0,wipe:0});
function newVisit(spots:Spot[],stickers:Sticker[]=[]):Visit{
  return {id:crypto.randomUUID(),spots,stickers:stickers.filter(s=>s.prop.startsWith('bow'))};
}
export function randomVisit(previous?:Visit){
  const n=Math.random()<.5?2:3,used=new Set<string>(),picked=new Set<string>(),spots:Spot[]=[];
  for(const kind of shuffled(kinds)){
    if(picked.size===n)break;
    if(kind==='cold'&&picked.has('toothache')||kind==='toothache'&&picked.has('cold'))continue;
    const {min,max,places}=ailments[kind];
    const free=shuffled(places).filter(x=>!used.has(x));
    if(free.length<min)continue;
    for(const anchor of free.slice(0,min+Math.floor(Math.random()*(max-min+1)))){
      used.add(anchor);spots.push(create(kind,anchor));
    }
    picked.add(kind);
  }
  return newVisit(spots,previous?.stickers);
}
export function firstClinic():Clinic{
  const visits=Object.fromEntries(patients.map(name=>[name,randomVisit()]));
  // An intentionally reproducible first bench. Repeat checkups use the native random rules.
  visits.puppy=newVisit([create('leaves','headL'),create('leaves','headR'),create('thorns','footL'),create('thorns','footR'),create('toothache','cheekR')]);
  visits.kitty=newVisit([create('sprain','pawL'),create('scrape','sideR')]);
  visits.bunny=newVisit([create('mud','pawL'),create('mud','pawR'),create('mud','footR'),create('tummy','tummy'),create('fleas','headL'),create('fleas','headR'),create('fleas','sideR')]);
  visits.piglet=newVisit([create('thorns','pawL'),create('thorns','footR'),create('cold','nose')]);
  return {active:null,last:null,visits,healed:{},cards:{},finds:[],bow:0,page:0,picked:null,archive:[]};
}
export function queue(c:Clinic,after=c.last){
  const offset=patients.indexOf(after??'')+1;
  const list=[...patients.slice(offset),...patients.slice(0,offset)];
  return [...list.filter(id=>!complete(c.visits[id])),...list.filter(id=>complete(c.visits[id]))];
}
export function reset(c:Clinic,animal:string) {
  const v=c.visits[animal];
  c.archive.push({animal,visit:structuredClone(v)});
  c.visits[animal]=randomVisit(v);c.picked=null;
}
export function place(v:Visit,prop:string,x:number,y:number,rotation=0) {
  if(v.stickers.length>=12)return false;
  v.stickers.push({prop,x,y,rotation});return true;
}
export function unlock(c:Clinic,id:string){
  if(!c.finds.includes(id))c.finds.push(id);
}
export function finish(c:Clinic,animal:string){
  const v=c.visits[animal];
  c.cards[animal]??=structuredClone(v.stickers);
  c.last=animal;c.healed[animal]=(c.healed[animal]??0)+1;
  unlock(c,'firstHeal');
  for(const spot of v.spots){
    const k=spot.kind;
    unlock(c,k==='mud'?'sparkleBath':k==='toothache'?'sweetTooth':k==='tummy'?'tummyHero':'gentleDoctor');
  }
  const total=Object.values(c.healed).reduce((a,b)=>a+b,0);
  if(total>=3)unlock(c,'clinicStar');
  if(total>=6||Object.keys(c.cards).length>=5)unlock(c,'superVet');
  c.page=4;c.picked=null;
  return {id:v.id,amount:5};
}
export function matches(spot:Spot,tool:string){
  const step=next(spot);
  return !!step&&(step.tool===tool||tool==='towel'&&spot.kind==='mud'&&spot.stage===1||
    tool==='tissue'&&spot.kind==='cold'&&spot.wipe<1);
}
export function work(s:Spot,tool:string,travel:number,seconds:number,assist=false){
  const step=next(s);
  if(!step||!matches(s,tool))return false;
  if(tool==='tissue'&&step.tool!=='tissue'){
    s.wipe=Math.min(1,s.wipe+(assist?1:travel/140));return false;
  }
  const gain=assist?1:step.rub?travel/step.rub:step.hold?seconds/step.hold:1;
  s.progress=Math.min(1,s.progress+Math.max(0,gain));
  if(s.progress<1)return false;
  s.stage++;s.progress=0;
  if(s.kind==='cold'&&s.stage===2&&s.wipe>=1)s.stage++;
  return true;
}
export function validVet(input:unknown):boolean {
  try{
    const c=input as Clinic;
    const stickers=(items:Sticker[])=>Array.isArray(items)&&items.length<=12&&items.every(s=>
      /^(bow[0-5]|bandage|cast)$/.test(s.prop)&&[s.x,s.y,s.rotation].every(Number.isFinite));
    const visit=(v:Visit)=>typeof v.id==='string'&&v.id.length>0&&stickers(v.stickers)&&(!v.peeled||stickers([v.peeled]))&&Array.isArray(v.spots)&&v.spots.length>0&&v.spots.every(s=>{
      const rule=ailments[s.kind];
      return rule.places.includes(s.anchor)&&Number.isInteger(s.stage)&&s.stage>=0&&s.stage<=rule.steps.length&&
        [s.progress,s.wipe].every(n=>Number.isFinite(n)&&n>=0&&n<=1);
    });
    return (c.active===null||patients.includes(c.active))&&(c.last===null||patients.includes(c.last))&&
      (c.picked===null||tools.includes(c.picked))&&Number.isInteger(c.page)&&c.page>=0&&c.page<5&&
      Number.isInteger(c.bow)&&c.bow>=0&&patients.every(id=>visit(c.visits[id]))&&
      Array.isArray(c.finds)&&c.finds.every(id=>finds.includes(id))&&
      Object.entries(c.cards).every(([id,items])=>patients.includes(id)&&stickers(items))&&
      Object.entries(c.healed).every(([id,n])=>patients.includes(id)&&Number.isSafeInteger(n)&&n>0)&&
      Array.isArray(c.archive)&&c.archive.every(a=>patients.includes(a.animal)&&visit(a.visit));
  }catch{return false;}
}
