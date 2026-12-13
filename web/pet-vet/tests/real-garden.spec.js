import {test,expect} from '@playwright/test';
import {current} from './real-fixtures.js';
import {path} from './garden-path.js';
test('garden | play, resume, collect and revisit',async({page})=>{
  test.setTimeout(90000);
  await page.goto('/#/garden');
  const root=page.locator('[data-room="garden"]');
  await expect(root).toBeVisible();
  for(const k of path){
    if(k==='reload'){
      const before=await current(page);
      await page.reload();await expect(root).toBeVisible();
      const after=await current(page);
      expect(after.games['garden']).toEqual(before.games['garden']);
      expect(after.receipts).toEqual(before.receipts);expect(after.coins).toBe(before.coins);continue;
    }
    if(k.startsWith('snap'))continue;
    const b=root.locator(k==='first'?'[data-do^="pick:"]':'[data-do="'+k+'"]').first();
    await b.click();await expect(root).not.toHaveAttribute('data-saving','true');await expect(root.locator('.sn-warn')).toHaveCount(0);
  }
  const end=await current(page);
  expect(Object.keys(end.receipts).some(k=>k.startsWith('garden:'))).toBeTruthy();
  expect(Object.values(end.receipts).reduce((a,b)=>a+b,0)).toBe(end.coins);
  await expect(root.locator('header b')).not.toHaveText('★ 0');
});
