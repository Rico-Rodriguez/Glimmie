// Run with node tests/bakery-local.mjs after art generation. Exercises the
// mounted UI with an isolated persisted API fixture, not production IndexedDB.
import assert from 'node:assert/strict';
import {createServer} from 'vite';
import {chromium} from '@playwright/test';
import config from '../playwright.config.js';
import art from '../art-tools/bakery-real.js';
await art();
const server = await createServer({configFile:false,server:{host:'127.0.0.1',port:5293,strictPort:true}});
await server.listen();
let browser;
try {
  browser=await chromium.launch({headless:true,...config.use.launchOptions});
  const p=await browser.newPage({viewport:{width:1050,height:788},reducedMotion:'reduce'});
  p.on('pageerror',e=>console.error('Page error:',e));
  await p.route('**/test-bakery',r=>r.fulfill({contentType:'text/html',body:'<!doctype html><body></body>'}));await p.goto('http://127.0.0.1:5293/test-bakery');
  await p.evaluate(async()=>{
    document.body.innerHTML='<div id="test"></div>';document.body.style.margin='0';
    const {mountBakery,validBakery}=await import('/src/real/bakery.ts');
    const host=document.getElementById('test');
    const api={read:()=>JSON.parse(localStorage.getItem('bakery')||'null'),coins:()=>Number(localStorage.getItem('purse')||0),
      save:async (data,award)=>{
        if(window.failNext){window.failNext=false;return false;}
        if(!validBakery(data))throw Error('invalid snapshot');
        localStorage.setItem('bakery',JSON.stringify(data));
        if(award){
          if(localStorage.getItem(award.id))throw Error('duplicate award');
          localStorage.setItem(award.id,'paid');localStorage.setItem('purse',String(api.coins()+award.amount));
        }
        return true;
      },home:()=>{},sound:()=>{},toggleMute:()=>true,muted:()=>true,onChange:()=>()=>{}};
    let release=mountBakery(host,api);
    window.remount=()=>{release();release=mountBakery(host,api);};
  });
  const snapshot=()=>p.evaluate(()=>JSON.parse(localStorage.getItem('bakery')));
  const b=id=>p.locator('[data-bake="'+id+'"]').last();
  const click=async id=>{await b(id).click({timeout:4000});};
  const snap=async name=>{
    await p.waitForTimeout(150);
    await p.screenshot({path:'test-results/bakery-'+name+'.png'});
  };
  const reload=async()=>p.evaluate(()=>window.remount());
  const stage=()=>p.locator('.bk').getAttribute('data-stage');
  await snap('counter');
  for (const kind of ['cupcake','cake','bungeoppang']) {
    await click('make:'+kind);
    if(kind==='cupcake') {
      await snap('mix');
      await p.setViewportSize({width:667,height:375});await snap('phone');
      await p.setViewportSize({width:390,height:844});await snap('portrait');
      await p.setViewportSize({width:1050,height:788});
      await p.evaluate(()=>{window.failNext=true;});await click('add:flour');await click('retry');
      assert.deepEqual((await snapshot()).added,[]);
      await click('park');await click('discard');await click('close');await click('resume');
    }
    if(kind==='cupcake'){
      const work=await p.locator('.bk-work svg').boundingBox();
      const midX=work.x+work.width/2,midY=work.y+work.height/2;
      const unit=Math.min(work.width,work.height*400/326)/600;
      const hold=async name=>{const box=await b('add:'+name).boundingBox();await p.mouse.move(box.x+box.width/2,box.y+box.height/2);await p.mouse.down();};
      await hold('flour');await p.mouse.move(midX,midY-60*unit);await p.waitForTimeout(220);
      assert.equal(await p.locator('.bk-flow').count(),1);
      await p.mouse.up();await reload();const dose=(await snapshot()).pours.flour;
      assert.ok(dose>0&&dose<1,'dose remains partial');
      await click('add:flour');await click('add:sugar');
      await hold('eggs');
      await p.mouse.move(midX,midY-194*unit);await p.mouse.move(midX,midY-93*unit);
      await p.mouse.up();await reload();assert.equal((await snapshot()).eggs,1);
      await click('knock');assert.equal((await snapshot()).eggs,2);
      await hold('eggs');
      for(let i=0;i<2;i++){await p.mouse.move(midX,midY-194*unit);await p.mouse.move(midX,midY-93*unit);}
      await p.mouse.up();assert.equal((await snapshot()).eggs,4);
      await click('add:milk');await click('add:butter');
    }else for(const k of ['flour','sugar','eggs','milk','butter'])await click('add:'+k);
    let s=await snapshot();await click('flavor:'+s.order.flavor);
    const box=await p.locator('.bk-work svg').boundingBox();
    const x=box.x+box.width/2,y=box.y+box.height/2;
    await p.mouse.move(x,y);await p.mouse.down();
    for(const [a,c] of [[18,0],[18,18],[0,18],[0,0]])await p.mouse.move(x+a,y+c,{steps:3});
    await p.mouse.up();await p.waitForTimeout(90);
    assert.ok((await snapshot()).mixed>0&&(await snapshot()).mixed<1,'closed stir is not a tap assist');
    const pool=(await snapshot()).pool;await reload();
    assert.ok(pool.travel>0&&pool.blobs.length>=21);assert.deepEqual((await snapshot()).pool,pool);
    await click('stir');await reload();assert.equal((await snapshot()).mixed,1);
    await click('next');await click('shape:'+(kind==='cake'?2:0));await click('pour');await reload();
    assert.equal((await snapshot()).pour,1.45);
    await click('pour');await click('bake');await p.waitForTimeout(550);await reload();
    if(kind==='cupcake')await snap('oven');
    await b('next').waitFor({state:'visible',timeout:6000});
    await click('next');await click('color:'+s.order.color);
    if(kind==='cake'){
      const work=await p.locator('.bk-work svg').boundingBox();
      const x=work.x+work.width/2,y=work.y+work.height*.66;
      await p.mouse.move(x,y);await p.mouse.down();
      for(const [a,c] of [[18,0],[18,18],[0,18],[0,0]])await p.mouse.move(x+a,y+c,{steps:3});
      await p.mouse.up();await p.waitForTimeout(90);
      assert.ok((await snapshot()).t.strokes.length&&!((await snapshot()).t.spread),'closed icing stroke remains partial');
      await reload();assert.equal((await snapshot()).t.strokes.length,1);
    }
    await click(kind==='cupcake'?'pipe':'spread');
    await click('next');await click('top:'+s.order.top);await reload();
    assert.equal((await snapshot()).t.drops.length,1);
    if(kind==='cupcake') {
      await snap('decor');
      await click('tint');for(let i=0;i<3;i++){
        assert.equal(await p.locator('.bk-shelf button').count(),4);await click('leaf');
      }
      assert.equal(await p.locator('.bk-shelf button').count(),1);await click('tint:-1');
      await click('tabPage');assert.ok(await p.locator('.bk-tools .bk-row button').count()<=4);await click('tabPage');
      await click('clear');await click('confirm');await click('undo');assert.equal((await snapshot()).t.drops.length,1);
    }
    await click('next');await reload();assert.equal(await stage(),'ready');
    if(kind==='cupcake')await snap('ready');
    await click('bell');await reload();assert.equal(await stage(),'happy');
    const count=(await snapshot()).served.length;
    assert.equal(count,['cupcake','cake','bungeoppang'].indexOf(kind)+1);
    await click('customer');await click('case');await click('preview:0');await click('replay');await click('bell');
    assert.equal((await snapshot()).served.length,count);await click('customer');
    console.log(kind,'saved, resumed, served and replayed without duplicate');
  }
} finally {await browser?.close();await server.close();}
