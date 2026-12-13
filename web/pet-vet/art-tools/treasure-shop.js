import {mkdir,copyFile,readFile,writeFile} from 'node:fs/promises';
import sharp from 'sharp';

// Swift draws some extras procedurally. Compose the equivalent native motifs
// here instead of making an unrelated icon set or shipping a read-only shelf.
const motifs={
  garden:['decor_crystal','decor_rainbow','decor_unicorn','decor_lotus'],
  aquarium:['decor/crystal','decor/rainbowCoral','decor/unicorn','decor/koiBridge'],
  dressup:['h_moonband','h_crown','p_wand'],
  fairies:['scene-chandelier','scene-carousel','teapot-jadeMint'],
  spa:['bomb-yuzu','toy-goldenDuck'],
  potionlab:['cauldron/cauldron','tools/paddle'],
  bakery:['cake_body0','top_crown'],
  icecream:['base_waffle','find_bingsuSnow'],
  pizza:['woodFiredChef','starCutter'],
  petvet:['tool:stethoscope','tool:bandage'],
  salon:['clip-royalDaenggi','tool-star-dryer'],
  tidy:['star','teddy'],
};
const details={
  h_hanbokCrown:['fairies','acc-daenggiRibbon'],p_fairyWand:['fairies','topper-starBurst'],
  heartCauldron:['potionlab','code/heart'],fairyLadle:['potionlab','code/sparkle'],
  goldenBungeo:['aquarium','fish/goldfish'],strawberryCrown:['bakery','top_strawberry'],
  unicornCone:['bakery','top_horn'],rainbowBingsu:['bakery','top_rainbow'],
  goldOven:['pizza','sparkle'],heartScope:['petvet','code:heart'],bowBandage:['petvet','prop:bow1'],
};
export default async function generate(){
  const dir='public/room/treasure-shop/',src='../../App/Resources/',out=[];
  await mkdir(dir,{recursive:true});
  const native=await readFile('../../App/Sources/Shared/Treasures.swift','utf8');
  const atlases={};
  for(const name of Object.keys(motifs))atlases[name]=JSON.parse(await readFile(src+'Games/Storybook/storybook-'+name+'.json','utf8')).items;
  const picture=(room,key,x=20,y=20,w=220)=>{
    const item=atlases[room][key];if(!item)throw Error('Missing treasure art: '+key);
    const box=item.artRect||item.bbox||item.ink||[0,0,...item.art];
    return '<svg x="'+x+'" y="'+y+'" width="'+w+'" height="'+w+'" viewBox="'+box.join(' ')+'">'+item.parts.map(p=>
      '<path d="'+p.d+'" fill="'+(p.fill||'none')+'" stroke="'+(p.stroke||'none')+'" stroke-width="'+(p.strokeWidth??1)+'" opacity="'+(p.opacity??1)+'"/>').join('')+'</svg>';
  };
  const num={};
  for(const [,id,game,amount] of native.matchAll(/Treasure\(id: "([^"]+)", game: "([^"]+)", price: (\d+)/g)){
    if(!Object.hasOwn(motifs,game))continue;
    const sku=id.split('/')[1], index=num[game]||0;num[game]=index+1;
    const route=({dressup:'dress-up',petvet:'pet-vet',potionlab:'potion-lab',icecream:'ice-cream'})[game]||game;
    const art=motifs[game][index],extra=details[sku];
    const broom='<path d="M165 45L95 158" stroke="#9e6d43" stroke-width="16"/><path d="M72 129Q120 129 140 185L85 243Q33 222 19 178Z" fill="#f2bf60"/>';
    let paths=sku==='starBroom'?broom+picture(game,art,127,3,78):picture(game,art);
    if(extra)paths+=picture(...extra,sku==='goldenBungeo'?47:130,sku==='heartCauldron'?100:9,sku==='goldenBungeo'?166:107);
    const svg='<svg xmlns="http://www.w3.org/2000/svg" width="260" height="260" stroke-linecap="round" stroke-linejoin="round">'+paths+'</svg>';
    const file=game+'-'+sku+'.webp';
    await sharp(Buffer.from(svg)).webp({quality:94}).toFile(dir+file);
    out.push({id,route,cost:Number(amount),file});
  }
  if(out.length!==30||new Set(out.map(d=>d.id)).size!==30)throw Error('Review changed native shop catalog');
  await writeFile(dir+'catalog.json',JSON.stringify(out));
  await copyFile(dir+'garden-crystal.webp',dir+'icon.webp');
  for(const name of ['coin','till','flip','boing','sparkle','tap'])await copyFile(src+'Sounds/'+name+'.wav',dir+name+'.wav');
}
