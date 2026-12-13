import {test,expect} from '@playwright/test';
import {current,id,scene} from './real-fixtures.js';
import {firstClinic,place,validVet} from '../src/real/vet-model.ts';

test.use({viewport:{width:1024,height:768},hasTouch:true});
async function kitty(page){
  await scene(page,'pet-vet');await id(page,'patient-kitty').tap();
  await expect(id(page,'vet-exam')).toHaveAttribute('data-animal','kitty');
}
async function approve(page){
  const [a,b]=(await page.locator('#real-question').innerText()).match(/\d+/g).map(Number);
  await id(page,'real-answer').fill(String(a+b));
  await id(page,'real-confirm').click();
}
test('thirteenth user sticker cannot evict a protected bow',()=>{
  const clinic=firstClinic();const visit=clinic.visits.kitty;
  for(let i=0;i<12;i++)place(visit,'bow'+(i%6),200+i,164);
  const before=structuredClone(visit.stickers);
  expect(place(visit,'bandage',200,440)).toBe(false);
  expect(visit.stickers).toEqual(before);expect(validVet(clinic)).toBe(true);
});
test('treatment keeps dressings out of custom inventory and preserves earned find before payout',async({page})=>{
  await kitty(page);
  for(let i=1;i<=2;i++){
    await id(page,'vet-help').tap();
    await expect.poll(async()=>(await current(page)).games['pet-vet'].visits.kitty.spots[0].stage).toBe(i);
  }
  const state=await current(page);
  expect(state.coins).toBe(0);
  expect(state.games['pet-vet'].finds).toContain('gentleDoctor');
  expect(state.games['pet-vet'].visits.kitty.stickers).toEqual([]);
  await page.reload();
  await expect(id(page,'vet-exam')).toBeVisible();
  await expect(page.locator('[data-testid^="peel-"]')).toHaveCount(0);
});
test('stale tool contact cannot overwrite newer care in a second tab',async({page,context})=>{
  await kitty(page);
  const tab=await context.newPage();
  await tab.goto(page.url());await expect(id(tab,'vet-help')).toBeVisible();
  const tile=await id(page,'tool-icepack').boundingBox();
  await page.mouse.move(tile.x+tile.width/2,tile.y+tile.height/2);await page.mouse.down();
  await id(tab,'vet-help').tap();
  await expect.poll(async()=>(await current(tab)).games['pet-vet'].visits.kitty.spots[0].stage).toBe(1);
  await expect(page.locator('#protection')).toBeVisible();
  await page.mouse.up();
  const after=await current(page);
  expect(after.games['pet-vet'].visits.kitty.spots[0]).toMatchObject({stage:1,progress:0});
  await tab.close();
});
test('an approved older import keeps a distinct healthy mirror available for export',async({page})=>{
  await kitty(page);
  const older=await current(page);
  await id(page,'vet-help').tap();
  await expect.poll(async()=>(await current(page)).rev).toBeGreaterThan(older.rev);
  const latest=await current(page);
  await current(page,'current',true);await page.reload();
  await expect(id(page,'real-recover')).toBeVisible();
  await page.locator('#file').setInputFiles({name:'earlier.json',mimeType:'application/json',buffer:Buffer.from(JSON.stringify(older))});
  await approve(page);
  await expect(id(page,'vet-exam')).toBeVisible();
  expect((await current(page)).games).toEqual(older.games);
  await id(page,'vet-home').tap();await page.locator('#grown').click();await page.locator('#archives').click();
  await approve(page);
  await expect(page.locator('#copies')).toContainText('revision '+latest.rev+' ');
});
