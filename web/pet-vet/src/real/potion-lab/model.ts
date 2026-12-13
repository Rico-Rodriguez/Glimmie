// PotionModel.swift: specificity wins over which ingredient fell in first.
export const friends=['unicorn','dragon','kitty','frog'];
export const ingredients=['fairyRose','mermaidWave','starGlitter','rainbowMane','frostFlake','bubbleBerry','dragonChili','sleepyLavender'];
export const names=['Fairy rose','Mermaid wave','Star glitter','Rainbow mane','Frost flake','Bubble berry','Dragon chili','Sleepy lavender'];
export const recipes=['love','mermaid','frost','moonlight','dream','dragon','galaxy','golden','rainbow','wild'];
export const needs=[[0,2],[1,5],[4,1],[7,2],[7,5],[6,2],[2,7,1],[2,0,6],[3,0,1],[4,6,3,7]];
export const colors=['#ff529e','#1cd4c4','#8ce6ff','#dfd6ff','#a882ff','#ff5a24','#5835c8','#ffc736','#ff8cd4','#6ee278'];
export const shapes=['heart','drop','tall','round','drop','square','star','diamond','star','square'];
export type Bottle={id:string;recipe:number;color:string};
export type Lab={friend:number;brews:number[];heat:boolean;night:boolean;mix:number;stand:Bottle[];effect:number;wish:number;finds:string[];selected:number};
export function fresh():Lab{return {friend:0,brews:[],heat:false,night:false,mix:0,stand:[],effect:-1,wish:0,finds:[],selected:-1};}
const index=(i:unknown,end:number,min=0)=>typeof i==='number'&&Number.isInteger(i)&&i>=min&&i<end;
export function valid(data:unknown){
  const s=data as Lab;
  return !!s&&index(s.friend,4)&&index(s.wish,10)&&index(s.selected,10,-1)&&index(s.effect,11,-1)&&
    typeof s.heat==='boolean'&&typeof s.night==='boolean'&&index(s.mix,5)&&Array.isArray(s.brews)&&
    s.brews.length<=40&&s.brews.every(i=>index(i,8))&&Array.isArray(s.stand)&&s.stand.length<=5&&
    s.stand.every(b=>!!b&&typeof b.id==='string'&&/^[a-f0-9-]{36}$/.test(b.id)&&index(b.recipe,11)&&/^#[a-f0-9]{6}$/i.test(b.color))&&
    new Set(s.stand.map(b=>b.id)).size===s.stand.length&&Array.isArray(s.finds)&&new Set(s.finds).size===s.finds.length&&
    s.finds.every(v=>[...recipes,'floatingUnicorn','rainbowUnicorn'].includes(v));
}
export function match(s:Lab){
  for(const i of [8,7,6,5,3,0,1,2,4]){
    if(i===5&&!s.heat||i===3&&!s.night)continue;
    if(needs[i].every(ingredient=>s.brews.includes(ingredient)))return i;
  }
  return new Set(s.brews).size>=4?9:10;
}
export function brewColor(s:Lab){
  const result=match(s);
  if(result<10)return colors[result];
  if(!s.brews.length)return '#8ddde6';
  const dyes=[0xfc76a2,0x51d6cd,0xffca46,0xcb8dea,0x94e9ff,0x729cff,0xff643f,0xab81db];
  return '#'+[16,8,0].map(k=>Math.round(s.brews.reduce((sum,i)=>sum+((dyes[i]>>k)&255),0)/s.brews.length).toString(16).padStart(2,'0')).join('');
}
