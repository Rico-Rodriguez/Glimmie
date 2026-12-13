const art=(name,alt)=>({src:'game-art/spa/'+name+'.webp',alt});
function step(goal,icon,[x,y,size],rows) {
  const choices=rows.map(([id,label,symbol])=>({id,label,icon:symbol,art:art(id,label)}));
  return {goal,icon,anchor:{x,y,size},suggested:choices[0].id,choices};
}
const toys = [['toy-duck','Duck','🐤'],['toy-whale','Whale','🐳'],['toy-boat','Sailboat','⛵'],['toy-turtle','Turtle','🐢']];
const bubbles = step('Make a bubble crown','🫧',[50,14,27],[['foam-cluster','Pile up foam','☁️'],['bubble-cluster','Blow bubbles','🫧'],['find-bubble-crown','Bubble crown','👑']]);
export default {
  id:'spa',title:'Bath Spa',icon:'🛁',hero:art('tub','A smiling doll in a tub with a golden star'),
  activities:[
    {id:'bath',title:'Bubble bath',icon:'🛁',steps:[
      step('Drop in a fizzy bath bomb','🫧',[23,56,17],[['bomb-rose','Rose','🌹'],['bomb-mint','Mint','🌿'],['bomb-rainbow','Rainbow','🌈'],['bomb-galaxy','Galaxy','🌌']]),
      step('Choose a bath tool','🧽',[72,53,21],[['tool-soap','Lather with soap','🧼'],['tool-sponge','Wash with a sponge','🧽'],['tool-shower','Spray water','🚿'],['tool-wand','Wave the bubble wand','🪄']]),
      bubbles
    ]},
    {id:'mask',title:'Fruit masks',icon:'🥒',hero:art('face','A relaxed face with closed eyes'),steps:[
      step('Smooth on a mask','🧴',[50,63.67,60],[['mask-cucumber','Cucumber mask','🥒'],['mask-strawberry','Strawberry mask','🍓'],['mask-honey','Honey mask','🍯'],['mask-blueberry','Blueberry mask','🫐']]),
      step('Add cool slices','🥒',[50,62,66.67],[['slice-cucumber','Cucumber','🥒'],['slice-orange','Orange','🍊'],['slice-kiwi','Kiwi','🥝'],['slice-berry','Berry','🍓']]),
      step('Add a cozy towel','🧖',[50,27,43],[['tool-towel','Folded towel','☁️'],['tool-sheep-towel','Sheep towel','🐑']])
    ]},
    {id:'toys',title:'Tub toys',icon:'🐤',steps:[
      step('Float a toy on the left','🐤',[22,53,25],toys),
      step('Float a friend on the right','🐳',[74,53,25],[...toys.slice(1),toys[0]]),
      step('Choose a splash','💦',[19,30,22],[['find-whale-fountain','Whale fountain','🐳'],['find-star-popper','Popping stars','⭐'],['bubble-cluster','Bubbles','🫧']])
    ]}
  ]
};
