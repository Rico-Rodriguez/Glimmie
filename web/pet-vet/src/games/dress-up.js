// Normalized placement follows art-tools/dress-up.cjs. Every layer survives the next step.
const art = (name, alt) => ({src: 'game-art/dress-up/'+name+'.webp', alt});
const full = [50,50,100];
function step(goal, icon, [x,y,size], options) {
  const choices = options.map(([id,label,symbol]) => ({id,label,icon:symbol,art:art(id,label)}));
  return {goal,icon,choices,suggested:choices[0].id,anchor:{x,y,size}};
}
const clothes = [['d-star','Star dress','⭐'],['d-mermaid','Mermaid dress','🧜‍♀️'],['d-tulip','Tulip dress','🌷'],['d-party','Party dress','🎉']];
const friends = [['bunny','Bunny','🐰'],['kitty','Kitten','🐱'],['puppy','Puppy','🐶'],['unicorn','Unicorn','🦄']];
const hats = [['h-crown','Gold crown','👑'],['h-bigbow','Ribbon bow','🎀'],['h-sunflower','Sunflower','🌻'],['h-starcrown','Star crown','🌟']];
const treats = [['p-cocoa','Cocoa','☕'],['p-icecream','Ice cream','🍦'],['p-cupcake','Cupcake','🧁'],['p-bubbles','Bubble wand','🫧']];
const shapes = [['Star','⭐'],['Heart','💗'],['Flower','🌼'],['Pearl','🫧']];
const theme = (key, noun) => shapes.map(([name,icon],i)=>[key+'-'+i,name+' '+noun,icon]);
const wear = options => step('Pick a dress','👗',[50,73.33,35.56],options);
const prop = options => step('Give her a prop','🧸',[70,64,25.33],options);
const finish = step('Choose a shower of confetti','🎉',full,theme('cheer','confetti'));
const activity = (id,title,icon,hero,steps) => ({id,title,icon,hero,steps,photo:true,reward:5});
const girl = art('girl','A smiling girl with two ponytails');
const friend = art('friend','A girl with two braids in a leaf-green dress');
const dancer = art('dancer','A dancer with two buns and a pink tutu');
export default {
  id:'dress-up', title:'Dress Up', icon:'👗', hero:girl,
  activities:[
    activity('outfit','Wardrobe','👗',girl,[
      wear(clothes),
      step('Slip on shoes','👟',[50,92.67,28.89],[['sh-bunny','Bunny slippers','🐰'],['sh-glitter','Gold shoes','✨'],['sh-rain','Rain boots','🌧️'],['sh-boots','Orange boots','🥾']]),
      step('Top the look','👑',[50,17.22,62.22],hats)
    ]),
    activity('makeup','Makeup','💄',art('closeup','A smiling face at the vanity'),[
      step('Dab her cheeks','💗',[50,68.33,62.96],[['b-hearts','Hearts','💗'],['b-freckles','Freckles','🟤'],['b-stars','Stars','🌟'],['b-lines','Blush stripes','🌸']]),
      step('Add face art','✨',[50,68.33,62.96],[['mk-moon','Moon','🌙'],['mk-gems','Jewels','💎'],['mk-rainbow','Rainbow','🌈'],['mk-glitter','Glitter','✨']])
    ]),
    activity('nails','Nail salon','💅',art('hand','Five nail tips and a star bracelet'),[
      step('Paint the nails','💅',full,[['polish-0','Rose pink','🌹'],['polish-1','Purple grape','🍇'],['polish-2','Mint green','🌿'],['polish-3','Tangerine','🍊']]),
      step('Press on a sticker','🌟',full,theme('sticker','stickers'))
    ]),
    activity('pets','Pet corner','🐾',friend,[
      step('Choose a companion','🐾',[24,79,39],friends),
      step('Dress your pet','🎀',[22,65,14],[['bow','Bow','🎀'],['flower','Flower','🌸'],['crown','Crown','👑'],['starclip','Star clip','⭐']]),
      step('Share something with your pet','🧁',[70,64,25.33],treats)
    ]),
    activity('playhouse','Playhouse','🏡',girl,[
      step('Invite a friend','🐾',[24,79,39],friends),
      prop([['p-book','Read a story','📘'],['p-teddy','Cuddle a bear','🧸'],['p-wand','Make magic','🪄'],['p-flower','Pick a flower','🌷']]),
      finish
    ]),
    activity('runway','Runway','💃',dancer,[
      wear([['d-rainbow','Rainbow dress','🌈'],['d-magic','Night sky dress','🌙'],['d-ballerina','Tutu','🩰'],['d-hearts','Heart dress','💚']]),
      step('Try on glasses','👓',[50,45.78,40],[['g-heart','Hearts','💕'],['g-star','Stars','⭐'],['g-round','Round glasses','👓'],['g-sun','Sunglasses','🕶️']]),
      finish
    ]),
    activity('photo','Photo studio','📷',friend,[
      step('Choose a headpiece','👑',[50,17.22,62.22],hats),
      prop(treats),
      step('Frame the photo','🖼️',full,theme('frame','frame'))
    ])
  ]
};
