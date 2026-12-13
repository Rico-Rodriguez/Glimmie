// Run from web/pet-vet after npm run build. This is a camera, not gameplay sign-off.
// node tests/real-proof.mjs home [room-id ...]    capture specific browser rooms
// node tests/real-proof.mjs --sheet              verify and assemble all 15 tiles
// GLIMMIE_PROOF=1 writes tracked proof/real; otherwise writes test-results/real.
import {chromium} from '@playwright/test';
import {preview} from 'vite';
import {existsSync} from 'node:fs';
import {readFile,mkdir,writeFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import assert from 'node:assert/strict';
import sharp from 'sharp';

const out=resolve(process.env.GLIMMIE_PROOF==='1'?'proof/real':'test-results/real');
const tiles=[
  ['home','Home'],['pet-vet-exam','Pet Vet'],['bakery-cupcake','Bakery'],
  ['dress-up','Dress Up'],['fairies','Fairies'],['salon','Salon'],
  ['spa','Spa'],['tidy','Tidy'],['garden','Garden'],
  ['aquarium','Aquarium'],['ice-cream','Ice Cream'],['pizza','Pizza'],
  ['potion-lab','Potion Lab'],['sticker-book','Sticker Book'],['treasure-shop','Treasure Shop'],
];
const ready={
  home:'.real-pair button',
  'dress-up':'canvas[data-art-ready="true"]',fairies:'canvas[data-art-ready="true"]',
  salon:'canvas[data-art-ready="true"]',spa:'[data-testid="spa-stage"][data-ready="true"]',
  ...Object.fromEntries(['tidy','garden','aquarium','ice-cream'].map(id=>[id,'[data-room="'+id+'"] [data-do]'])),
  ...Object.fromEntries(['pizza','potion-lab','treasure-shop'].map(id=>[id,'[data-testid="'+id+'-ready"]'])),
};
// Real in-game actions only. Pet Vet/Bakery use real-parity.spec.js, and Sticker
// Book is captured after a real earned discovery in its own integration test.
const taps={
  spa:['[data-item="bomb-rose"]','[data-testid="spa-next"]','[data-item="sponge-cloud"]'],
  tidy:['[data-do="classic"]','[data-do="level:0"]','[data-do="pick:0"]','[data-do="assist"]'],
  pizza:['heart crust','Toss dough','Roll dough','Roll dough','Spread tomato sauce','Cheeses','Sprinkle mozzarella','Toppings','Add pepperoni','Add pepperoni'],
  garden:['seed','seed:0','plot:1','plot:1','seed','seed:1','plot:2','plot:2','rain'].map(k=>'[data-do="'+k+'"]'),
  'potion-lab':['Fairy rose','Star glitter','Stir','Bottle potion','Fairy rose','Star glitter','Stir'],
  'ice-cream':['[data-do="scoop:2"]','[data-do="tops"]','More','[data-do="top:4"]'],
  'treasure-shop':[], // default four-item shelf
};

async function inspect(bytes,id){
  const pic=sharp(bytes);
  const {width,height,format}=await pic.metadata();
  assert.deepEqual([width,height,format],[1024,768,'jpeg'],id+' must be a fresh landscape JPEG');
  const {entropy,channels}=await pic.stats();
  assert(entropy>2&&channels.some(c=>c.stdev>15),id+' appears blank');
  return pic;
}

async function capture(browser,url,id){
  assert(Object.hasOwn(ready,id),'Unknown capture: '+id);
  const context=await browser.newContext({viewport:{width:1024,height:768},deviceScaleFactor:1,hasTouch:true});
  try {
    const page=await context.newPage(),errors=[];
    page.setDefaultTimeout(15000);
    page.on('pageerror',e=>errors.push(e.message));
    page.on('response',r=>{if(r.status()>=400)errors.push(r.status()+' '+r.url())});
    page.on('requestfailed',r=>{
      if(r.failure()?.errorText!=='net::ERR_ABORTED')errors.push(r.url()+' '+r.failure()?.errorText);
    });
    await page.goto(url+'#/'+(id==='home'?'':id));
    await page.locator(ready[id]).first().waitFor({state:'visible'});
    for(const step of taps[id]??[]){
      const b=step.startsWith('[')?page.locator(step):page.getByRole('button',{name:step,exact:true});
      await b.tap();
    }
    if(id==='spa')await page.waitForTimeout(1400); // wait for the one-shot foam burst
    if(id==='garden')await page.waitForTimeout(5000); // photograph the blooms, not bare earth
    await page.waitForLoadState('networkidle');
    await page.waitForFunction(()=>[...document.querySelectorAll('svg use')].every(el=>{
      if(!el.getClientRects().length)return true;
      const r=el.getBBox();return r.width>0&&r.height>0;
    }));
    await page.evaluate(async()=>{
      await document.fonts.ready;
      const seen=new Set();
      for(const el of document.querySelectorAll('body *')){
        if(!el.getClientRects().length)continue;
        for(const match of getComputedStyle(el).backgroundImage.matchAll(/url\(["']?([^"')]+)["']?\)/g))seen.add(match[1]);
      }
      await Promise.all([...document.images].filter(el=>el.src&&el.getClientRects().length).map(el=>el.decode()));
      await Promise.all([...seen].map(async src=>{const image=new Image();image.src=src;await image.decode()}));
      await new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)));
    });
    assert.equal(await page.locator('#protection').isVisible(),false,'blocked save');
    assert.equal(await page.locator('button:visible').count()>0,true,'missing controls');
    if(id!=='home')assert.equal(await page.locator('.real-pair').count(),0,'room fell back to home');
    const bytes=await page.screenshot({type:'jpeg',quality:94});
    assert.deepEqual(errors,[],id+' had asset or runtime errors: '+errors.join('; '));
    await inspect(bytes,id);
    await writeFile(resolve(out,id+'.jpg'),bytes);
    console.log(id,bytes.length);
  }finally{await context.close()}
}

async function sheet(){
  const layers=[],hashes=new Set();
  for(const [i,[id,label]] of tiles.entries()){
    const bytes=await readFile(resolve(out,id+'.jpg'));
    const pic=await inspect(bytes,id);
    const hash=(await pic.resize(20,15).greyscale().raw().toBuffer()).toString('hex');
    assert(!hashes.has(hash),'Repeated scene: '+id);
    hashes.add(hash);
    const left=16+i%3*448,top=18+Math.floor(i/3)*378;
    const title=Buffer.from('<svg xmlns="http://www.w3.org/2000/svg" width="432" height="38"><text x="2" y="27" font-family="Arial,sans-serif" font-size="25" font-weight="bold" fill="#4e395a">'+label+'</text></svg>');
    layers.push({input:title,left,top},{input:await sharp(bytes).resize(432,324).png().toBuffer(),left,top:top+38});
  }
  const info=await sharp({create:{width:1360,height:1908,channels:3,background:'#fff8ed'}})
    .composite(layers).jpeg({quality:88,mozjpeg:true}).toFile(resolve(out,'contact.jpg'));
  console.log('contact.jpg',info.size);
}

const ids=process.argv.slice(2).filter(x=>x!=='--sheet');
assert(process.argv.length>2,'Specify room IDs or --sheet');
await mkdir(out,{recursive:true});
if(ids.length){
  const server=await preview({configFile:false,preview:{host:'127.0.0.1',port:5188,strictPort:true}});
  const win='C:/Program Files/Google/Chrome/Application/chrome.exe';
  let browser;
  try {
    browser=await chromium.launch({executablePath:existsSync(win)?win:undefined,args:['--enable-unsafe-swiftshader']});
    for(const id of ids)await capture(browser,'http://127.0.0.1:5188/',id);
  }finally{await browser?.close();await server.close()}
}
if(process.argv.includes('--sheet'))await sheet();
