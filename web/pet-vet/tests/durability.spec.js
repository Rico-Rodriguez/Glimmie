import { expect, test } from '@playwright/test';
import { byId, choice, games, key, loaded, openGame, playStep, testId, visit } from './journeys.js';

test.use({ hasTouch: true, viewport: { width: 820, height: 1180 } });

test('PWA manifest, service worker and art for all games work without a network', async ({ page, context }) => {
  test.setTimeout(90_000);
  await page.goto('/');
  await page.evaluate(() => navigator.serviceWorker.ready.then(() => true));
  await page.reload();
  await expect.poll(() => page.evaluate(() => !!navigator.serviceWorker.controller)).toBe(true);
  await context.setOffline(true);
  await page.reload();
  const manifest = await page.evaluate(async () => {
    const href = document.querySelector('link[rel="manifest"]').href;
    return (await fetch(href)).json();
  });
  expect(['standalone', 'fullscreen', 'minimal-ui']).toContain(manifest.display);
  expect(manifest.start_url).toBeTruthy();
  expect(manifest.icons.some(icon => icon.sizes.includes('192x192'))).toBe(true);
  expect(manifest.icons.some(icon => icon.sizes.includes('512x512'))).toBe(true);
  const urls = new Set(manifest.icons.map(icon => icon.src));
  for (const game of games) {
    urls.add('/room/' + game.id + '.webp');
    if (game.hero) urls.add(game.hero.src);
    for (const activity of game.activities) {
      if (activity.hero) urls.add(activity.hero.src);
      for (const step of activity.steps) for (const c of step.choices)
        if (c.art) urls.add(c.art.src);
    }
  }
  const broken = await page.evaluate(async urls => {
    const errors = [];
    for (let i = 0; i < urls.length; i += 12) {
      await Promise.all(urls.slice(i, i + 12).map(async src => {
        try {
          const img = new Image();
          img.src = src;
          await img.decode();
          if (!img.naturalWidth || !img.naturalHeight) errors.push(src);
        } catch { errors.push(src); }
      }));
    }
    return errors;
  }, [...urls]);
  expect(broken).toEqual([]);
});

test('a legacy paid visit migrates without another payout', async ({ page }) => {
  await page.goto('/');
  await expect(testId(page, 'game-dress-up')).toBeVisible();
  await page.evaluate(() => new Promise((resolve, reject) => {
    const req = indexedDB.open('glimmie-pet-vet');
    req.onerror = () => reject(req.error);
    req.onsuccess = () => {
      const tx = req.result.transaction('visit', 'readwrite');
      const store = tx.objectStore('visit');
      store.delete('world');
      store.delete('world-backup');
      store.put({ version: 1, visit: 3, step: 2, coins: 15, receipt: 3 }, 'current');
      tx.oncomplete = () => { req.result.close(); resolve(); };
      tx.onabort = () => reject(tx.error);
    };
  }));
  await page.reload();
  await expect(testId(page, 'coins')).toHaveText('15');
  await page.goto('/#/pet-vet/paw');
  await loaded(page, 2);
  await page.reload();
  await loaded(page, 2);
  const state = await visit(page);
  expect(state.coins).toBe(15);
  expect(state.creations).toEqual([
    expect.objectContaining({ key: 'pet-vet/paw', run: 3, picks: ['swab', 'bandage'] })
  ]);
  await expect(testId(page, 'celebration')).toBeHidden();
});

test('a failed shop commit cannot debit, grant ownership or destroy a creation', async ({ page }) => {
  const vet = byId('pet-vet'), paw = vet.activities[0];
  await openGame(page, vet);
  await playStep(page, paw, 0);
  await playStep(page, paw, 1);
  const shop = byId('treasure-shop'), shelf = shop.activities[0];
  await openGame(page, shop);
  await playStep(page, shelf, 0);
  const before = await visit(page);
  const item = shelf.steps[1].choices.find(c => c.cost === 5);
  await page.evaluate(() => {
    const put = IDBObjectStore.prototype.put;
    IDBObjectStore.prototype.put = function (value, key) {
      const request = put.call(this, value, key);
      if (key === 'world' && value.owned.length > 0) this.transaction.abort();
      return request;
    };
  });
  await choice(page, item.id).tap();
  await expect(page.getByRole('dialog')).toBeVisible();
  await page.reload();
  await loaded(page, 1);
  expect(await visit(page)).toEqual(before);
  expect(await visit(page, 'backup')).toEqual(before);
  await playStep(page, shelf, 1, item);
  const after = await visit(page);
  expect(after.creations[0]).toEqual(before.creations[0]);
  expect(after.owned).toEqual([key(shop, shelf) + '/' + item.id]);
  expect(after.coins).toBe(0);
  expect(await visit(page, 'backup')).toEqual(after);
});
