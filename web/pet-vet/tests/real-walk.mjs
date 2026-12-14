// Run after npm run build. Keep proof separate from Playwright's disposable test-results.
import { preview } from 'vite';
import { chromium } from '@playwright/test';
import { existsSync } from 'node:fs';
import { strict as assert } from 'node:assert';
const out='playtest/'+(process.argv[2]||'final');
const sizes=[[1024,768],[844,390],[390,844],[1366,768]];
const rooms=['pet-vet','bakery','dress-up','fairies','salon','spa','tidy','garden','aquarium','ice-cream','pizza','potion-lab','sticker-book','treasure-shop'];
const server=await preview({configFile:false,preview:{host:'127.0.0.1',port:5196,strictPort:true}});
const chrome='C:/Program Files/Google/Chrome/Application/chrome.exe';
let browser;
try{
  browser=await chromium.launch({executablePath:existsSync(chrome)?chrome:undefined,args:['--enable-unsafe-swiftshader']});
  const page=await browser.newPage({hasTouch:true,serviceWorkers:'block',reducedMotion:'reduce'});
  page.setDefaultTimeout(8000);
  const errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  page.on('response',r=>{if(r.status()>=400)errors.push(r.status()+' '+r.url())});
  const home=page.getByRole('button',{name:'Home',exact:true});
  const resize=([width,height])=>page.setViewportSize({width,height});
  async function shoot(name,dimensions=sizes){
    for(const size of dimensions){
      await resize(size);
      await page.waitForTimeout(240);
      await page.evaluate(async()=>{
        await document.fonts.ready;
        await Promise.all([...document.images].filter(el=>el.src&&el.getClientRects().length).map(i=>i.decode()));
        await new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)));
      });
      const icons=await page.locator('.real-room button:is([aria-label="Home"],[aria-label="Sound"],[data-do="mute"],[data-bake="mute"])').evaluateAll(nodes=>nodes.map(b=>{
        const icon=getComputedStyle(b,'::before');
        return [b.getAttribute('aria-label'),icon.width,icon.height,icon.maskImage!=='none'];
      }));
      for(const [key,w,h,masked] of icons)assert(masked&&parseFloat(w)>=18&&parseFloat(h)>=18,name+' '+key+' icon '+w+' × '+h);
      const issues=await page.evaluate(()=>[...document.querySelectorAll('#root button')].flatMap(b=>{
        const r=b.getBoundingClientRect();
        if(!r.width||!r.height||b.disabled||!b.checkVisibility())return [];
        // Hidden parts of a scroll strip, keyboard-only Spa proxies, and
        // the tank behind the fish do not have independent tap targets.
        if(b.matches('.aq-water,[data-hit]')||getComputedStyle(b).pointerEvents==='none')return [];
        const x=r.x+r.width/2,y=r.y+r.height/2;
        const strip=b.closest('.at-more')?.getBoundingClientRect();
        if(strip&&(x<strip.left||x>strip.right||y<strip.top||y>strip.bottom))return [];
        const hit=document.elementFromPoint(x,y);
        if(hit?.closest('button')===b)return [];
        return [b.getAttribute('aria-label')||b.dataset.do||b.innerText];
      }));
      if(issues.length)console.log(name,size[0],'miss',issues.slice(0,8).join(','));
      await page.screenshot({path:out+'/'+size[0]+'/'+name+'.jpg',quality:92});
    }
    await resize(sizes[0]);
  }
  await resize(sizes[0]);
  await page.goto('http://127.0.0.1:5196/');
  for(const [i,room] of rooms.entries()){
    const card=page.getByTestId('game-'+room);
    await page.locator('.real-pair button').first().waitFor();
    for(let j=0;j<4&&!await card.isVisible();j++)await page.getByTestId('next-page').tap();
    if(i%4===0)await shoot('home-'+(1+i/4));
    await card.tap();
    await page.waitForURL('**/#/'+room);
    await home.waitFor();
    if(['dress-up','fairies','salon'].includes(room))await page.locator('canvas[data-art-ready="true"]').first().waitFor();
    if(room==='spa')await page.locator('[data-testid="spa-stage"][data-ready="true"]').waitFor();
    await page.waitForLoadState('networkidle');
    await shoot(room);
    if(room==='pet-vet'){
      await page.getByTestId('patient-kitty').tap();
      await page.getByTestId('spot-0').waitFor();
      await shoot('kitty');
    }
    if(room==='bakery'){
      await page.locator('[data-bake="make:cupcake"]').tap();
      await page.locator('[data-bake="add:flour"]').waitFor();
      await shoot('cupcake');
    }
    const tap=key=>page.locator('[data-do="'+key+'"]').tap();
    const button=name=>page.getByRole('button',{name,exact:true}).tap();
    if(room==='tidy'){
      for(const key of ['classic','level:0','pick:0'])await tap(key);
      const r=await page.locator('.td-hot').boundingBox();
      await page.touchscreen.tap(r.x+r.width/2,r.y+r.height/2);
      await page.locator('.sn-note').filter({hasText:'1 /'}).waitFor();
      await shoot('tidy-board');
    }
    if(room==='garden'){
      for(const key of ['seed','seed:0','plot:1','plot:1','seed','seed:1','plot:2','plot:2','rain'])await tap(key);
      await page.waitForTimeout(5000);
      await shoot('garden-bloom');
    }
    if(room==='ice-cream'){
      await tap('scoop:2');await tap('tops');await button('More');await tap('top:4');
      await shoot('ice-toppings');
    }
    if(room==='pizza'){
      for(const key of ['heart crust','Toss dough','Roll dough','Roll dough','Spread tomato sauce','Cheeses','Sprinkle mozzarella','Toppings','Add pepperoni'])await button(key);
      await shoot('pizza-prep');
    }
    if(room==='potion-lab'){
      for(const key of ['Fairy rose','Star glitter','Stir','Bottle potion'])await button(key);
      await shoot('potion-bottle');
    }
    if(room==='spa'){
      for(const sel of ['[data-item="bomb-rose"]','[data-testid="spa-next"]','[data-item="sponge-cloud"]'])await page.locator(sel).tap();
      await page.waitForTimeout(1400);
      await shoot('spa-foam');
    }
    await home.tap();
    await page.waitForURL('**/#/');
    await card.waitFor();
    console.log(room,'returned');
  }
  assert.deepEqual(errors,[]);
}finally{await browser?.close();await server.close()}
