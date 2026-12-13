export type Art={src:string;alt:string};
export type Choice={id:string;label:string;icon:string;art?:Art;cost?:number};
export type Step={goal:string;icon:string;choices:Choice[];suggested?:string;anchor?:{x:number;y:number;size?:number}};
export type Activity={id:string;title:string;icon:string;hero?:Art;steps:Step[];reward?:number;photo?:boolean;shuffle?:boolean};
export type Game={id:string;title:string;icon:string;hero?:Art;activities:Activity[]};
const order=['dress-up','fairies','salon','spa','pet-vet','bakery','tidy','garden','aquarium','ice-cream','pizza','potion-lab','sticker-book','treasure-shop'];
export const games=Object.values(import.meta.glob<Game>('./games/*.js',{eager:true,import:'default'}))
  .sort((a,b)=>order.indexOf(a.id)-order.indexOf(b.id));
export const catalog=new Map<string,{game:Game;activity:Activity}>();
for(const game of games) for(const activity of game.activities){
  const key=game.id+'/'+activity.id;
  if(catalog.has(key) || !activity.steps.length || activity.steps.some(s=>!s.choices.length||s.choices.length>4))
    throw Error('Invalid activity: '+key);
  catalog.set(key,{game,activity});
}

// A new shuffle is generated only at an explicit new run, never while resuming.
export function steps(a:Activity,run:number) {
  if(!a.shuffle) return a.steps;
  const offset=(run-1)%a.steps.length;
  return [...a.steps.slice(offset),...a.steps.slice(0,offset)];
}
export const itemKey=(key:string,c:Choice)=>key+'/'+c.id;
