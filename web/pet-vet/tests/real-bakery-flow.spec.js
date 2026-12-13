import { test, expect } from '@playwright/test';
import { bake, current, scene } from './real-fixtures.js';

test.use({ viewport:{width:1024,height:768}, hasTouch:true });

async function action(page, name, keyboard=false) {
  const target = bake(page,name).last();
  for(let i=0;i<4&&!await target.isVisible()&&await bake(page,'more').isVisible();i++)
    await bake(page,'more').tap();
  await expect(target).toBeVisible();
  await expect(target).toHaveAccessibleName(/\S/);
  const rev = (await current(page)).rev;
  if (keyboard) await target.press('Enter');
  else await target.tap();
  await expect.poll(async () => (await current(page)).rev, {message:name}).toBeGreaterThan(rev);
}

async function reloadAt(page, stage) {
  const before=(await current(page)).games.bakery;
  await page.reload();
  await expect(page.locator('.bk')).toHaveAttribute('data-stage',stage);
  const after=(await current(page)).games.bakery;
  if (!before.baking) expect(after).toEqual(before);
  else {
    expect(after.heat).toBeGreaterThanOrEqual(before.heat);
    expect(after.t).toEqual(before.t);
    expect(after.pour).toBe(before.pour);
  }
}

for (const kind of ['cake','cupcake','bungeoppang']) {
  test('Bakery '+kind+': cold resume at each station, save creation, serve and replay without paying twice', async ({page}) => {
    test.setTimeout(65000);
    await scene(page,'bakery');
    await action(page,'make:'+kind);
    await action(page,'add:flour');
    await reloadAt(page,'mix');
    for (const name of ['sugar','eggs','milk','butter']) await action(page,'add:'+name);
    await action(page,'flavor:10');
    await action(page,'stir',true);
    await action(page,'next');
    await action(page,kind==='cake'?'shape:1':'shape:0');
    await action(page,'pour');
    await reloadAt(page,'bake');
    await action(page,'pour');
    await action(page,'bake');
    await expect.poll(async () => (await current(page)).games.bakery.heat).toBeGreaterThan(0);
    await reloadAt(page,'bake');
    await expect(bake(page,'next')).toBeVisible({timeout:12000});
    await action(page,'next');
    await action(page,'color:8');
    await action(page,kind==='cupcake'?'pipe':'spread',true);
    await reloadAt(page,'frost');
    await action(page,'next');
    await action(page,'top:flower');
    await reloadAt(page,'decorate');
    const drop = (await current(page)).games.bakery.t.drops[0];
    expect(drop.name).toBe('flower');
    await action(page,'park');
    await reloadAt(page,'counter');
    await action(page,'resume');
    expect((await current(page)).games.bakery.t.drops[0]).toEqual(drop);
    await action(page,'next');
    await reloadAt(page,'ready');
    const before = await current(page);
    expect(before.coins).toBe(0);
    if (kind==='cake') {
      // Interrupt between accepting the bell and durable commit.
      await page.evaluate(() => {
        const put = IDBObjectStore.prototype.put;
        IDBObjectStore.prototype.put = function(value, key) {
          const request = put.call(this, value, key);
          if(key === 'current' && value.coins > 0) this.transaction.abort();
          return request;
        };
      });
      await bake(page,'bell').tap();
      await expect(page.locator('#protection')).toBeVisible();
      expect(await current(page)).toEqual(before);
      expect(await current(page,'backup')).toEqual(before);
      await reloadAt(page,'ready');
    }
    await action(page,'bell');
    await reloadAt(page,'happy');
    const sale = await current(page);
    const paid = kind==='cake'?5:4;
    expect(sale.coins).toBe(paid);
    expect(sale.receipts).toEqual({['bakery:'+before.games.bakery.id]:paid});
    expect(sale.games.bakery.served).toHaveLength(1);
    expect(sale.games.bakery.served[0].t).toEqual(before.games.bakery.t);
    await action(page,'customer');
    await bake(page,'case').tap();
    await bake(page,'preview:0').tap();
    await action(page,'replay');
    await action(page,'bell');
    await reloadAt(page,'happy');
    const replay = await current(page);
    expect(replay.coins).toBe(paid);
    expect(replay.receipts).toEqual(sale.receipts);
    expect(replay.games.bakery.served).toEqual(sale.games.bakery.served);
  });
}
