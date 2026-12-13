import {test,expect} from '@playwright/test';
import {current,scene,id} from './real-fixtures.js';

test.use({viewport:{width:1024,height:768},hasTouch:true});
const rooms={
  'pet-vet':'[data-testid="vet-next"]',bakery:'.bk[data-stage="counter"]',
  'dress-up':'canvas[data-art-ready="true"]',fairies:'canvas[data-art-ready="true"]',
  salon:'canvas[data-art-ready="true"]',spa:'[data-testid="spa-stage"][data-ready="true"]',
  ...Object.fromEntries(['tidy','garden','aquarium','ice-cream'].map(id=>[id,'[data-room="'+id+'"] [data-do]'])),
  ...Object.fromEntries(['pizza','potion-lab','treasure-shop'].map(id=>[id,'[data-testid="'+id+'-ready"]'])),
  'sticker-book':'[data-testid="album-sheet"]'
};

test('offline install: four drawers, all fourteen rooms, protected receipt and card after cold reloads',async({page,context})=>{
  test.setTimeout(210000);
  const errors=[];
  page.on('pageerror',error=>errors.push(error.message));
  page.on('response',response=>{if(response.status()>=400)errors.push(response.status()+' '+response.url())});
  page.on('requestfailed',request=>{
    if(request.failure()?.errorText!=='net::ERR_ABORTED')errors.push(request.url()+' '+request.failure()?.errorText);
  });
  await scene(page,'pet-vet');
  await id(page,'patient-kitty').tap();
  for(let step=1;step<=4;step++){
    await id(page,'vet-help').tap();
    await expect.poll(async()=>(await current(page)).games['pet-vet'].visits.kitty.spots
      .reduce((sum,spot)=>sum+spot.stage,0)).toBe(step);
  }
  await expect(id(page,'vet-next')).toBeVisible();
  const first=await current(page);
  expect(first.coins).toBe(5);
  expect(first.games['pet-vet'].cards.kitty).toBeDefined();
  await page.evaluate(async()=>{await navigator.serviceWorker.ready});
  await page.reload();
  await expect(id(page,'vet-next')).toBeVisible();
  expect(await page.evaluate(()=>!!navigator.serviceWorker.controller)).toBe(true);
  await context.setOffline(true);
  await page.goto('/');
  const cards=page.locator('[data-testid^="game-"]');
  await expect(cards.first()).toBeVisible();
  const order=[];
  for(let i=0;i<4;i++){
    const list=await cards.evaluateAll(els=>els.map(el=>el.dataset.testid.slice(5)));
    expect(list.length).toBeGreaterThan(0);
    expect(list.length).toBeLessThanOrEqual(4);
    order.push(...list);
    await id(page,'next-page').tap();
  }
  expect([...order].sort()).toEqual(Object.keys(rooms).sort());
  for(const game of order){
    await test.step(game,async()=>{
      await scene(page,game);
      const ready=page.locator(rooms[game]).first();
      await expect(ready).toBeVisible({timeout:15000});
      await page.reload();
      await expect(ready).toBeVisible({timeout:15000});
      await expect(page.locator('#protection')).toBeHidden();
      expect(await page.evaluate(()=>navigator.onLine)).toBe(false);
      const after=await current(page);
      expect(after.coins).toBe(first.coins);
      expect(after.receipts).toEqual(first.receipts);
      expect(after.games['pet-vet'].cards).toEqual(first.games['pet-vet'].cards);
      expect(errors).toEqual([]);
    });
  }
});
