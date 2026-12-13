import {test,expect} from '@playwright/test';
import {current} from './real-fixtures.js';
import {path} from './aquarium-path.js';
test('aquarium | play, resume, collect and revisit',async({page})=>{
  test.setTimeout(90000);
  await page.goto('/#/aquarium');
  const root=page.locator('[data-room="aquarium"]');
  await expect(root).toBeVisible();
  for(const k of path){
    if(k==='reload'){
      const before=await current(page);
      await page.reload();await expect(root).toBeVisible();
      const after=await current(page);
      expect(after.games['aquarium']).toEqual(before.games['aquarium']);
      expect(after.receipts).toEqual(before.receipts);expect(after.coins).toBe(before.coins);continue;
    }
    if(k.startsWith('snap'))continue;
    const b=root.locator(k==='first'?'[data-do^="pick:"]':'[data-do="'+k+'"]').first();
    await b.click();await expect(root).not.toHaveAttribute('data-saving','true');await expect(root.locator('.sn-warn')).toHaveCount(0);
  }
  const end=await current(page);
  expect(Object.keys(end.receipts).some(k=>k.startsWith('aquarium:'))).toBeTruthy();
  expect(Object.values(end.receipts).reduce((a,b)=>a+b,0)).toBe(end.coins);
  await expect(root.locator('header b')).not.toHaveText('★ 0');
});
