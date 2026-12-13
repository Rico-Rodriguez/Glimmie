import {readFile,writeFile,copyFile,mkdir} from 'node:fs/promises';
import sharp from 'sharp';

const source='../../App/Resources/';
const dest='public/room/sticker-book/';
const chapters={
  "pet-vet": "firstHeal sparkleBath gentleDoctor sweetTooth tummyHero bowStylist clinicStar superVet",
  "bakery": "firstBake cakeArtist cupcakeStar bungeoppang koreanStrawberryCake fiveStarBaker",
  "dress-up": "runwayStar outfitSet petBestie nailArtist glamMakeup colorAlchemist storyDirector photoQueen",
  "fairies": "firstFairy wandMagic musicChime compactParty rainbowCollection silkFairy",
  "salon": "firstCut rainbowStylist bubbleWash updoArtist sparkleCrown salonStar",
  "spa": "rainbowBath bubbleCrown sneezeGiggle cucumberZen strawberryMask whaleFountain starPopper cozyWrap",
  "tidy": "firstRoom kitchenWhiz cozyCloset toyMaster colorSorter tidyChampion",
  "garden": "pinkSunflower blueTulip glowDaisy pinkLavender purpleCarrot goldTomato whiteStrawberry giantPumpkin bunny frog snail hedgehog bluebird owl hummingbird",
  "aquarium": "galaxyGoldfish blueClownfish goldenAngelfish pinkTetra mintPuffer opalBetta goldenGuppy tealSeahorse starlightAxolotl lavenderSeaBunny pastelNarwhal crab octopus jellyfish turtle babyFish pearl",
  "ice-cream": "scoopMaster swirlStar smoothiePop bingsuSnow rainbowSundae happyParlor",
  "pizza": "firstPizza doughTosser woodFiredChef cheesePull threeStarPizzaiolo masterChef",
  "potion-lab": "love mermaid frost moonlight dream dragon galaxy golden rainbow wild rainbowUnicorn floatingUnicorn"
};
const colors=['#ffc4bc','#ffdb93','#f8c7d8','#c9c2ed','#bddeff','#93e1d8','#ffd693','#badb9d','#a6dcee','#efc6f1','#ffb699','#c8c4f9'];
const prefix={'pet-vet':'find:',salon:'find-',spa:'find-',fairies:'find-','ice-cream':'find_','potion-lab':'finds/'};
const swaps={
  bakery:['oven','cake_body1','cupcake_top','pan','top_strawberry','top_star'],
  tidy:['filler-book-open','teapot','shirt','teddy','crayon','star'],
  'dress-up':['h_starcrown','d_rainbow','p_teddy','mk_gems','mk_heart','mk_rainbow','p_book','g_star']
};
const garden=['sunflower','tulip','daisy','lavender','carrot','tomato','strawberry','pumpkin'];
const hue=[-65,212,15,-62,-109,32,0,0];
function sprite(item){
  const box=item.artRect??item.thumb??item.ink??[0,0,...item.art];
  const paths=item.parts.map(p=>'<path d="'+p.d+'" fill="'+(p.fill??'none')+'" stroke="'+(p.stroke??'none')+'" stroke-width="'+(p.strokeWidth??0)+'" opacity="'+(p.opacity??1)+'" stroke-linecap="round" stroke-linejoin="round"/>').join('');
  return sharp(Buffer.from('<svg xmlns="http://www.w3.org/2000/svg" width="304" height="304" viewBox="'+box.join(' ')+'">'+paths+'</svg>'));
}
export default async function build(){
  await mkdir(dest,{recursive:true});
  const pages=[];
  for(const [id,list] of Object.entries(chapters)){
    const file=source+'Games/Storybook/storybook-'+id.replace('-','')+'.json';
    const dict=JSON.parse(await readFile(file,'utf8')).items;
    const ids=list.split(' ');
    await Promise.all(ids.map(async(key,n)=>{
      let art=swaps[id]?.[n]??(prefix[id]??'')+key;
      if(id==='aquarium')art=n<11?'rare/'+key:n<16?'visitors/'+key:'hidden/sunkenPearl';
      if(id==='garden')art=n<8?'plant_'+garden[n]:'visitor_'+key;
      if(!dict[art])throw Error('Missing native sticker '+id+' / '+art);
      let sticker=sprite(dict[art]);
      if(id==='garden'&&n<8)sticker=sticker.modulate({hue:hue[n],saturation:n===6?.13:1,brightness:n===6?1.38:1});
      await sticker.webp({quality:90}).toFile(dest+id+'-'+key+'.webp');
    }));
    if(id==='tidy')await sprite(dict['filler-book-open']).webp({quality:94}).toFile(dest+'icon.webp');
    pages.push({id,ids,color:colors[pages.length]});
  }
  await writeFile(dest+'book.json',JSON.stringify(pages));
  for(const s of ['flip','sparkle','tap','fanfare','pop'])await copyFile(source+'Sounds/'+s+'.wav',dest+s+'.wav');
}
