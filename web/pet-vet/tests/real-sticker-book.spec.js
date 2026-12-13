import {test,expect} from '@playwright/test';
import {current,id} from './real-fixtures.js';

test.use({viewport:{width:1024,height:768},hasTouch:true,reducedMotion:'reduce'});
test('Sticker Book: real Vet discoveries, unseen marks, taps, navigation, resume; no separate payout',async({page})=>{
  await page.goto('/#/sticker-book');
  await expect(id(page,'album-count')).toHaveText('0 / 8');
  await id(page,'sticker-firstHeal').tap();
  await expect(id(page,'sticker-firstHeal')).toHaveAttribute('data-found','false');
  await id(page,'album-source').tap();
  await id(page,'patient-kitty').tap();
  for(let n=0;n<4;n++){
    await id(page,'vet-help').tap();
    await expect.poll(async()=> (await current(page)).games['pet-vet'].visits.kitty.spots.reduce((s,t)=>s+t.stage,0)).toBe(n+1);
  }
  const cured=await current(page);
  expect(cured.coins).toBe(5);
  expect(cured.album['pet-vet']).toEqual(expect.arrayContaining(['firstHeal','gentleDoctor']));
  await page.goto('/#/sticker-book');
  await expect(id(page,'album-count')).toHaveText('2 / 8');
  await expect(id(page,'sticker-firstHeal')).toHaveAccessibleName(/New/);
  await id(page,'sticker-firstHeal').focus();
  await page.keyboard.press('Enter');
  await page.evaluate(async()=>{await document.fonts.ready;await Promise.all([...document.images].map(i=>i.decode()));});
  await page.screenshot({path:(process.env.GLIMMIE_PROOF?'proof/real':'test-results')+'/sticker-book.jpg',quality:91});
  await id(page,'album-next').tap();
  await expect.poll(async()=> (await current(page)).games['sticker-book'].leaf).toBe(1);
  await page.reload();
  await expect(id(page,'sticker-tummyHero')).toBeVisible();
  await id(page,'album-previous').tap();
  await expect(id(page,'sticker-firstHeal')).not.toHaveAccessibleName(/New/);
  await id(page,'chapter-bakery').tap();
  await expect(id(page,'album-count')).toHaveText('0 / 6');
  const end=await current(page);
  expect(end.games['pet-vet']).toEqual(cured.games['pet-vet']);
  expect(end.receipts).toEqual(cured.receipts);
  expect(end.coins).toBe(cured.coins);
});
test('Sticker Book: all 12 source catalogs have decodable illustrations and unique ids',async({page})=>{
  await page.goto('/#/sticker-book');
  await expect(id(page,'album-sheet')).toBeVisible();
  const result=await page.evaluate(async()=>{
    const base='/room/sticker-book/';
    const pages=await (await fetch(base+'book.json')).json();
    const keys=pages.flatMap(p=>p.ids.map(k=>p.id+'-'+k));
    await Promise.all(keys.map(async key=>{const image=new Image();image.src=base+key+'.webp';await image.decode();}));
    return [pages.length,keys.length,new Set(keys).size];
  });
  expect(result).toEqual([12,104,104]);
});
