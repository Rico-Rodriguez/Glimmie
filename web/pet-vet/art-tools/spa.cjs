const {art,fit,doll,spa,place,star,item,paths} = require('./character.cjs');
const draw = art('spa');
const pic = (id,...args)=>fit(spa[id],...args);
const girl = doll({back:'hb_buns',front:'hf_swept',outfit:'d_sailor',eyes:'e_dreamy'});
const crop = '<clipPath id="bust"><rect width="900" height="652"/></clipPath>';
const tub = crop+pic('tub-back',450,576,820)+pic('faucet',789,359,107,222)+
  '<g clip-path="url(#bust)">'+place(girl,-62,-72)+'</g>'+pic('water-surface',450,537,804,150)+
  pic('claw-foot',200,826,75,112)+pic('claw-foot',700,826,75,112)+pic('tub-front',450,709,809)+
  pic('foam-cluster',446,529,234)+pic('bubble-cluster',786,577,130)+star(448,684,63);
(async()=>{
  await draw('tub',tub);
  await draw('face',girl,[212,35,600,600]);
  for(const key of ['mask-strawberry','mask-cucumber','mask-honey','mask-blueberry']) {
    // Paint the cream behind the existing brows, eye and smile paths.
    const color = spa[key].parts[0].fill;
    const cream = '<path d="M357 349 Q512 287 667 349 Q684 447 609 495 Q510 543 411 495 Q340 447 357 349" fill="'+color+'"/>';
    const spots = [[394,405],[607,453],[388,446],[547,357],[570,463]].map(([x,y])=>'<circle cx="'+x+'" cy="'+y+'" r="10" fill="#fff" opacity=".41"/>').join('');
    await draw(key,cream+spots+item('br_soft')+item('e_dreamy')+item('n_button')+item('m_grin'),[332,237,360,360],315);
  }
  const slice = (x,color,seed) => '<circle cx="'+x+'" cy="200" r="73" fill="'+color+'"/><circle cx="'+x+'" cy="200" r="59" fill="'+seed+'"/>'+
    [0,60,120,180,240,300].map(a=>'<ellipse cx="'+x+'" cy="169" rx="7" ry="15" fill="#fff7cd" transform="rotate('+a+' '+x+' 200)"/>').join('');
  for(const [key,c,s] of [['cucumber','#569b66','#a4d887'],['orange','#ec983b','#ffd26d'],['kiwi','#8d9253','#b6d366'],['berry','#e76e87','#ffb9b4']]) await draw('slice-'+key,slice(109,c,s)+slice(291,c,s),[0,0,400,400],280);
  for(const id of ['toy-duck','toy-whale','toy-boat','toy-turtle','bomb-rose','bomb-mint','bomb-galaxy','bomb-rainbow','tool-sponge','tool-soap','tool-wand','tool-shower','tool-towel','tool-sheepTowel','foam-cluster','bubble-cluster','find-bubbleCrown','find-whaleFountain','find-starPopper']) {
    await draw(id.replace(/[A-Z]/g,x=>'-'+x.toLowerCase()),pic(id,450,450,830),undefined,190);
  }
})();
