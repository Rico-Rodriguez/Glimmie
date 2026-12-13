const art = (name,alt)=>({src:'game-art/salon/'+name+'.webp',alt});
function step(goal,icon,[x,y,size],rows) {
  const choices = rows.map(([id,label,symbol])=>({id,label,icon:symbol,art:art(id,label)}));
  return {goal,icon,anchor:{x,y,size},suggested:choices[0].id,choices};
}
const full = [50,50,100];
const pin = step('Pin a clip','🎀',[69,26,19],[['bow','Bow','🎀'],['butterfly','Butterfly','🦋'],['star','Star','⭐'],['heart','Heart','💗']]);
export default {
  id:'salon',title:'Hair Salon',icon:'💇',hero:art('client','A smiling client in a salon cape'),
  activities:[
    {id:'style',title:'Cut and color',icon:'✂️',photo:true,steps:[
      step('Choose a hairstyle','✂️',full,[['bob','Short bob','💇'],['curls','Soft curls','🌀'],['braids','Braids','🥨'],['twin','Ponytails','👧']]),
      step('Dye the fringe','🎨',[50,40.125,62.5],[['berry','Berry pink','🍓'],['ocean','Ocean blue','🌊'],['lilac','Lilac purple','💜'],['honey','Honey gold','🍯']]),
      pin
    ]},
    {id:'wash',title:'Wash and dry',icon:'🫧',photo:true,steps:[
      step('Lather the shampoo','🫧',[50,22,50],[['foam-0','Rose foam','🌹'],['foam-1','Mint foam','🌿'],['foam-2','Grape foam','🍇'],['foam-3','Lemon foam','🍋']]),
      step('Rinse the bubbles','🚿',full,[['rinse','Rinse with water','🚿']]),
      step('Finish the wash','💨',full,[['towel','Pat with a towel','🧻'],['dryer','Blow dry','💨'],['star-dryer','Star dryer','🌟'],['comb','Comb gently','🪮']])
    ]},
    {id:'clips',title:'Clip studio',icon:'🎀',photo:true,steps:[
      step('Clip the left side','🌼',[31,26,19],[['pearl','Pearl pin','🦪'],['flower','Flower pin','🌸'],['daisy','Daisy pin','🌼'],['ribbon','Ribbon pin','🎗️']]),
      pin,
      step('Add a centerpiece','💎',[50,19,16],[['daenggi','Daenggi ribbon','🎀'],['leaf','Fresh leaf','🍃'],['scrunchie','Scrunchie','🌺'],['heartjewel','Heart jewel','💎']])
    ]}
  ]
};
