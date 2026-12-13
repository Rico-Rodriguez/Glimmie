import {test,expect} from '@playwright/test';
import {current} from './real-fixtures.js';
import {path} from './tidy-path.js';
test('tidy | play, resume, collect and revisit',async({page})=>{
  test.setTimeout(90000);
  await page.goto('/#/tidy');
  const root=page.locator('[data-room="tidy"]');
  await expect(root).toBeVisible();
  for(const k of path){
    if(k==='reload'){
      const before=await current(page);
      await page.reload();await expect(root).toBeVisible();
      const after=await current(page);
      expect(after.games['tidy']).toEqual(before.games['tidy']);
      expect(after.receipts).toEqual(before.receipts);expect(after.coins).toBe(before.coins);continue;
    }
    if(k.startsWith('snap'))continue;
    const b=root.locator(k==='first'?'[data-do^="pick:"]':'[data-do="'+k+'"]').first();
    await b.click();await expect(root).not.toHaveAttribute('data-saving','true');await expect(root.locator('.sn-warn')).toHaveCount(0);
  }
  await root.locator('[data-do="menu"]').click();
  await root.locator('[data-do="shuffle"]').click();
  await root.locator('[data-do="level:1"]').click();
  for(let j=0;j<16&&!(await root.locator('[data-do="next"]').count());j++){
    await root.locator('[data-do^="pick:"]').first().click();
    await root.locator('[data-do="assist"]').click();
    await expect(root).not.toHaveAttribute('data-saving','true');
  }
  await expect(root.locator('[data-do="next"]')).toBeVisible();
  const paid=await current(page);await page.reload();await expect(root).toBeVisible();
  expect(paid.coins).toBe(13);
  expect((await current(page)).receipts).toEqual(paid.receipts);
  const end=await current(page);
  expect(Object.keys(end.receipts).some(k=>k.startsWith('tidy:'))).toBeTruthy();
  expect(Object.values(end.receipts).reduce((a,b)=>a+b,0)).toBe(end.coins);
  await expect(root.locator('header b')).not.toHaveText('★ 0');
});
