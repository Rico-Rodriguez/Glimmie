const {art,fit,fairy,star} = require('./character.cjs');
const draw = art('fairies');
const pic = (id,...args)=>fit(fairy[id], ...args);
const dust = star(119,160,36)+star(791,246,44)+star(162,522,17)+star(752,473,22);
(async()=>{
  await draw('stage',dust+pic('station-danceStage',450,706,585,366));
  await draw('mirror',pic('scene-wingSalonMirror',450,450,872));
  await draw('maker',pic('fairy-star',282,495,487,708)+dust);
  await draw('tea',pic('fairy-berry',450,372,410,548)+pic('scene-teaTableSurface',450,710,880,330)+pic('tea-cupPlate',452,698,244,168));
  for(const id of ['fairy-berry','fairy-moon','fairy-heart','fairy-cloud','fairy-blossom','fairy-honey','fairy-dewdrop','fairy-silk','wing-star','wing-butterfly','wing-berry','wing-dewdrop','acc-bow','acc-crown','acc-flower','acc-starClip','shaft-goldTwist','shaft-mintVine','shaft-lilacStar','shaft-pearlPink','topper-heartGem','topper-starBurst','topper-crescentMoon','topper-blossomCrown','ribbon-roseSilk','ribbon-starlightGold','ribbon-lavenderMist','ribbon-rainbowStream','teapot-rosePetal','teapot-moonberry','teapot-sunflowerHoney','teapot-jadeMint','treat-macaron','treat-hwajeon','treat-berryTart','treat-bungeoppang','sugarStar-sunbeam','sugarStar-pixieMint','sugarStar-cloudPearl','sugarStar-rainbowPrism']) {
    await draw(id.replace(/[A-Z]/g,x=>'-'+x.toLowerCase()),pic(id,450,450,860),undefined,/^(wing|fairy)-/.test(id)?420:200);
  }
  for(const id of ['heart','star','blossom','crescent']) await draw('stamp-'+id,pic('stamp-'+id,147,397,111)+pic('stamp-'+id,753,397,111),undefined,350);
  for(const id of ['note','heart','petal','bubble']) await draw('fx-'+id,[[140,440,95],[160,277,69],[735,446,88],[777,342,122],[651,142,77]].map(a=>pic('fx_'+id,...a)).join(''),undefined,400);
})();
