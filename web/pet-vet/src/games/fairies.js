const art = (name,alt)=>({src:'game-art/fairies/'+name+'.webp',alt});
function step(goal,icon,[x,y,size],rows) {
  const choices = rows.map(([id,label,symbol])=>({id,label,icon:symbol,art:art(id,label)}));
  return {goal,icon,anchor:{x,y,size},suggested:choices[0].id,choices};
}
const berry = art('fairy-berry','Berry Fairy');
export default {
  id:'fairies', title:'Fairies', icon:'🧚', hero:berry,
  activities:[
    {id:'stage',title:'Fairy dance',icon:'🎶',hero:art('stage','A starry dance stage'),steps:[
      step('Invite a dancer','🧚',[50,40,68],[['fairy-berry','Berry Fairy','🍓'],['fairy-moon','Moon Fairy','🌙'],['fairy-heart','Heart Fairy','💗'],['fairy-cloud','Cloud Fairy','☁️']]),
      step('Pin a headpiece','🎀',[40,19,20],[['acc-bow','Bow','🎀'],['acc-flower','Flower','🌸'],['acc-star-clip','Star clip','⭐'],['acc-crown','Crown','👑']]),
      step('Start the show','🎶',[50,50,100],[['fx-note','Make music','🎵'],['fx-heart','Blow kisses','💗'],['fx-petal','Scatter petals','🌸'],['fx-bubble','Blow bubbles','🫧']])
    ]},
    {id:'wings',title:'Wing salon',icon:'🦋',hero:art('mirror','A round salon mirror'),steps:[
      step('Choose wings','🦋',[50,55,87],[['wing-star','Star wings','⭐'],['wing-butterfly','Butterfly wings','🦋'],['wing-berry','Berry wings','🍓'],['wing-dewdrop','Dewdrop wings','💧']]),
      step('Try them on a fairy','🧚',[50,45,63],[['fairy-blossom','Blossom Fairy','🌸'],['fairy-honey','Honey Fairy','🍯'],['fairy-dewdrop','Dewdrop Fairy','💧'],['fairy-silk','Silk Fairy','🎀']]),
      step('Stamp both wings','💮',[50,55,89],[['stamp-heart','Hearts','💗'],['stamp-star','Stars','⭐'],['stamp-blossom','Blossoms','🌸'],['stamp-crescent','Moons','🌙']])
    ]},
    {id:'wand',title:'Wand maker',icon:'🪄',hero:art('maker','Star Fairy waiting for a wand'),steps:[
      step('Choose a handle','🪄',[66,53,43],[['shaft-gold-twist','Gold twist','🌟'],['shaft-mint-vine','Mint vine','🌿'],['shaft-lilac-star','Lilac star','💜'],['shaft-pearl-pink','Pink pearl','🦪']]),
      step('Tie a ribbon','🎀',[77,42,24],[['ribbon-rose-silk','Rose silk','🌹'],['ribbon-starlight-gold','Starlight gold','⭐'],['ribbon-lavender-mist','Lavender mist','🪻'],['ribbon-rainbow-stream','Rainbow','🌈']]),
      step('Add the magic tip','✨',[82,33,29],[['topper-heart-gem','Heart gem','💗'],['topper-star-burst','Starburst','⭐'],['topper-crescent-moon','Crescent moon','🌙'],['topper-blossom-crown','Blossom crown','🌸']])
    ]},
    {id:'tea',title:'Pixie tea',icon:'🫖',hero:art('tea','Berry Fairy at her tea table'),steps:[
      step('Pour tea','🫖',[22,65,35],[['teapot-rose-petal','Rose petal tea','🌹'],['teapot-moonberry','Moonberry tea','🫐'],['teapot-sunflower-honey','Sunflower honey tea','🌻'],['teapot-jade-mint','Jade mint tea','🌿']]),
      step('Drop in a sugar star','⭐',[50,69,15],[['sugar-star-sunbeam','Sunbeam','☀️'],['sugar-star-pixie-mint','Pixie mint','🌿'],['sugar-star-rainbow-prism','Rainbow prism','🌈'],['sugar-star-cloud-pearl','Cloud pearl','☁️']]),
      step('Serve a sweet','🧁',[76,74,27],[['treat-macaron','Macaron','🍪'],['treat-hwajeon','Flower cake','🌸'],['treat-berry-tart','Berry tart','🍓'],['treat-bungeoppang','Fish-shaped pastry','🐟']])
    ]}
  ]
};
