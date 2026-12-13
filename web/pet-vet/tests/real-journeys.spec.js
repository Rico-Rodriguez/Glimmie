import { test, expect } from '@playwright/test';
import { current, id, scene, bake } from './real-fixtures.js';

test.use({ viewport:{width:1024,height:768}, hasTouch:true });

async function kitty(page) {
  await scene(page,'pet-vet');
  await id(page,'patient-kitty').tap();
  await expect(id(page,'vet-exam')).toHaveAttribute('data-animal','kitty');
  await expect.poll(async () => (await current(page)).games['pet-vet']?.active).toBe('kitty');
  return (await current(page)).games['pet-vet'].visits.kitty;
}

async function assist(page, action='tap') {
  const before = await current(page);
  const help = id(page,'vet-help');
  await expect(help).toHaveAccessibleName(/\S/);
  if (action === 'keyboard') await help.press('Enter');
  else await help.tap();
  await expect.poll(async () => (await current(page)).rev).toBeGreaterThan(before.rev);
  return current(page);
}

test('clinic: both needs persist across reloads; one receipt and card after healing', async ({page}) => {
  const patient = await kitty(page);
  const rid = 'pet-vet:' + patient.id;
  for(let i = 1; i <= 4; i++) {
    const save = await assist(page,i % 2 ? 'keyboard' : 'tap');
    const visit = save.games['pet-vet'].visits.kitty;
    expect(visit.spots.reduce((n,a) => n + a.stage, 0)).toBe(i);
    expect(save.coins).toBe(i === 4 ? 5 : 0);
    expect(save.receipts).toEqual(i === 4 ? {[rid]:5} : {});
    await page.reload();
    await expect(id(page,'vet-exam')).toHaveAttribute('data-animal','kitty');
    const resumed = await current(page);
    expect(resumed.games['pet-vet'].visits.kitty).toEqual(visit);
    expect(resumed.receipts).toEqual(save.receipts);
    expect(resumed.coins).toBe(save.coins);
  }
  await expect(id(page,'vet-next')).toBeVisible();
  expect((await current(page)).games['pet-vet'].cards.kitty).toBeDefined();
  await page.reload();
  await expect(id(page,'vet-coins')).toHaveText('5');
  expect((await current(page)).receipts).toEqual({[rid]:5});
});

test('aborted clinic transaction cannot lose the last step or pay twice', async ({page}) => {
  const patient = await kitty(page);
  for(let i=0;i<3;i++) await assist(page);
  const before = await current(page);
  await page.evaluate(() => {
    const put = IDBObjectStore.prototype.put;
    IDBObjectStore.prototype.put = function(value, key) {
      const req = put.call(this, value, key);
      if(key === 'current' && value.coins > 0) this.transaction.abort();
      return req;
    };
  });
  await id(page,'vet-help').tap();
  await expect(page.locator('#protection')).toBeVisible();
  expect(await current(page)).toEqual(before);
  expect(await current(page,'backup')).toEqual(before);
  await page.reload();
  await expect(id(page,'vet-exam')).toHaveAttribute('data-animal','kitty');
  const saved = await assist(page);
  expect(saved.receipts).toEqual({['pet-vet:' + patient.id]:5});
  expect(saved.coins).toBe(5);
});

test('two simultaneous treatments cannot double the final reward', async ({page,context}) => {
  const patient = await kitty(page);
  for (let i=0;i<3;i++) await assist(page);
  const other = await context.newPage();
  await other.goto(page.url());
  await expect(id(other,'vet-exam')).toHaveAttribute('data-animal','kitty');
  await Promise.all([page,other].map(p => id(p,'vet-help').evaluate(b => b.click())));
  await expect.poll(async () => (await current(page)).coins).toBe(5);
  await other.close();
  await page.reload();
  await expect(id(page,'vet-coins')).toHaveText('5');
  expect((await current(page)).receipts).toEqual({['pet-vet:' + patient.id]:5});
});

test('damaged current save stays protected until adult approves recovery', async ({page}) => {
  await kitty(page);
  const before = await assist(page);
  expect(await current(page,'backup')).toEqual(before);
  await current(page,'current',true);
  await page.reload();
  await expect(id(page,'real-recover')).toBeVisible();
  await id(page,'real-recover').tap();
  await id(page,'real-answer').fill('999');
  await id(page,'real-confirm').tap();
  await expect(id(page,'real-answer')).toBeVisible();
  expect(await current(page)).toEqual({damaged:true});
  const prompt = await page.locator('#real-question').innerText();
  const [,a,b] = prompt.match(/(\d+)\s*\+\s*(\d+)/);
  await id(page,'real-answer').fill(String(Number(a) + Number(b)));
  await id(page,'real-confirm').tap();
  await expect(id(page,'vet-exam')).toHaveAttribute('data-animal','kitty');
  const restored = await current(page);
  expect(restored.games).toEqual(before.games);
  expect(restored.receipts).toEqual(before.receipts);
});

test('both games keep separate in-progress saves offline', async ({page,context}) => {
  await kitty(page);
  const first = await assist(page);
  await page.evaluate(() => navigator.serviceWorker.ready.then(() => true));
  await scene(page,'bakery');
  await bake(page,'make:cupcake').tap();
  await bake(page,'add:flour').tap();
  await expect.poll(async () => (await current(page)).games.bakery?.added).toContain('flour');
  const second = await current(page);
  await context.setOffline(true);
  await page.reload();
  await expect(page.locator('.bk')).toHaveAttribute('data-stage','mix');
  expect((await current(page)).games.bakery).toEqual(second.games.bakery);
  await page.goto('/#/pet-vet');
  await page.reload();
  await expect(id(page,'vet-exam')).toHaveAttribute('data-animal','kitty');
  const final = await current(page);
  expect(final.games['pet-vet'].visits.kitty).toEqual(first.games['pet-vet'].visits.kitty);
  expect(final.games.bakery).toEqual(second.games.bakery);
  expect(final.coins).toBe(0);
});
