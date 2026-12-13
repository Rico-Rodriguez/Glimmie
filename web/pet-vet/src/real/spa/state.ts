export const bombs=['rose','sunshine','ocean','mint','galaxy','rainbow','yuzu'];
export const tints=['cloud','berry','lavender','mint'];
export const masks=['cucumber','strawberry','honey','blueberry'];
export const toys=['duck','boat','whale','turtle','goldenDuck'];
export const finds=['rainbowBath','bubbleCrown','sneezeGiggle','cucumberZen','strawberryMask','whaleFountain','starPopper','cozyWrap'];
export const categories=['fizz','wash','pamper','toys'];
export const trays=[bombs.map(x=>'bomb-'+x).concat('soap'),tints.map(x=>'sponge-'+x).concat('shower'),
  masks.map(x=>'mask-'+x).concat(['cucumbers','towel','sheepTowel','mist']),toys.map(x=>'toy-'+x).concat('wand')];
export type Toy={kind:string,x:number,y:number,dx:number,dy:number};
export type Point={x:number,y:number};
export type Scene={
  level:number; running:boolean; draining:boolean; color:string; waiting:string; soap:number;
  toys:Toy[];foam:Array<Point & {t:number}>;style:number;mask:number[];
  eyes:boolean; towel:boolean; cap:number; fog:boolean; wiped:boolean[];stars:number; bubbles:Point[];
};
export type Visit=Scene & {v:1; finds:string[]; completed:number; hold:boolean; receipt:string; tab:number; page:number; prior:Scene|null; keeps:Scene[]};
export function fresh():Scene{return {level:131,running:false,draining:false,color:'',waiting:'',soap:5,
  toys:[{kind:'duck',x:576,y:478,dx:0,dy:0}],foam:[],style:0,mask:Array(320).fill(-1),
  eyes:false,towel:false,cap:-1,fog:false,wiped:Array(484).fill(false),stars:0,bubbles:[]};}
export function start():Visit{return {...fresh(),v:1,finds:[],completed:0,hold:false,receipt:crypto.randomUUID(),tab:0,page:0,prior:null,keeps:[]};}
const inRange=(x:number,min:number,max:number)=>Number.isFinite(x)&&x>=min&&x<=max;
const inList=(x:number,n:number)=>Number.isInteger(x)&&inRange(x,0,n-1);
const point=(p:Point)=>p&&inRange(p.x,0,1024)&&inRange(p.y,0,760);
const scene=(s:Scene)=>!!s&&inRange(s.level,0,156)&&['','rainbow',...bombs].includes(s.color)&&['',...bombs].includes(s.waiting)&&
  [s.running,s.draining,s.eyes,s.towel,s.fog].every(b=>typeof b==='boolean')&&inRange(s.soap,0,25)&&
  Array.isArray(s.toys)&&s.toys.length<=10&&s.toys.every(t=>point(t)&&toys.includes(t.kind)&&Number.isFinite(t.dx)&&Number.isFinite(t.dy))&&
  Array.isArray(s.foam)&&s.foam.length<=28&&s.foam.every(p=>point(p)&&inList(p.t,4))&&
  Array.isArray(s.wiped)&&s.wiped.length===484&&s.wiped.every(t=>typeof t==='boolean')&&
  Array.isArray(s.mask)&&s.mask.length===320&&s.mask.every(k=>inList(k+1,5))&&
  inList(s.cap+1,5)&&inList(s.style,3)&&inList(s.stars,5)&&Array.isArray(s.bubbles)&&s.bubbles.length<=8&&s.bubbles.every(point);
export function valid(data:unknown):boolean{
 const s=data as Visit;
 return scene(s)&&s.v===1&&Array.isArray(s.finds)&&s.finds.every(k=>finds.includes(k))&&Number.isSafeInteger(s.completed)&&s.completed>=0&&
  typeof s.hold==='boolean'&&typeof s.receipt==='string'&&/^[a-f0-9-]{36}$/.test(s.receipt)&&inList(s.tab,4)&&inList(s.page,2)&&
  (s.prior===null||scene(s.prior))&&Array.isArray(s.keeps)&&s.keeps.every(scene);
}
export function snapshot(s:Visit):Scene{
 const copy=fresh();for(const k of Object.keys(copy) as (keyof Scene)[])Object.assign(copy,{[k]:s[k]});
 return structuredClone(copy);
}
export function hint(s:Visit){
 const r=Math.floor(s.completed/3);
 return [r%2?'toy-whale':'bomb-rose',['sponge-cloud','cucumbers','mask-cucumber'][r%3],'towel'][s.completed%3];
}
export function pointFor(i:number,cols:number,x:number,y:number,w:number,h:number,rows:number){
 return {x:x+(i%cols+.5)*w/cols,y:y+(Math.floor(i/cols)+.5)*h/rows};
}
export const maskCell=(i:number)=>pointFor(i,20,171,229,222,181,16);
export const fogCell=(i:number)=>pointFor(i,22,528,108,220,224,22);
export const clamp=(v:number,min:number,max:number)=>Math.max(min,Math.min(max,v));
export const near=(p:Point,x:number,y:number,r:number)=>Math.hypot(p.x-x,p.y-y)<r;
export function onFace(p:Point){
 return ((p.x-282)/92)**2+((p.y-313)/94)**2<=1&&!near(p,234,330,33)&&!near(p,330,330,33)&&!near(p,282,379,26);
}
export function itemArt(k:string){
 if(k.startsWith('sponge-'))return 'tool-sponge-'+tints.indexOf(k.slice(7));
 return k.includes('-')?k:'tool-'+k;
}
export const label=(id:string)=>id.replace(/([a-z])([A-Z])/g,'$1 $2').replaceAll('-',' ');
