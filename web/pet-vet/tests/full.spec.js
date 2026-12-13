import { test, expect } from '@playwright/test';
import {
  games, byId, key, openGame, loaded, choice, pick, playStep, visit, testId, answer
} from './journeys.js';

test.use({ hasTouch: true, viewport: { width: 390, height: 844 } });

test('inventory has every route, accessible choices and valid next-step hints', () => {
  expect(games.map(g => g.id)).toEqual(['dress-up', 'fairies', 'salon', 'spa', 'pet-vet',
    'bakery', 'tidy', 'garden', 'aquarium', 'ice-cream', 'pizza', 'potion-lab',
    'sticker-book', 'treasure-shop']);
  expect(byId('dress-up').activities.map(a => a.id)).toEqual(expect.arrayContaining(
    ['makeup', 'nails', 'pets', 'playhouse', 'runway', 'photo']));
  expect(byId('tidy').activities.map(a => a.id)).toEqual(expect.arrayContaining(
    ['classic', 'shuffle', 'unpacking']));
  for (const game of games) {
    expect(game.activities.length).toBeGreaterThan(0);
    expect(new Set(game.activities.map(a => a.id)).size).toBe(game.activities.length);
    for (const activity of game.activities) {
      expect(activity.steps.length, key(game, activity)).toBeGreaterThan(1);
      for (const step of activity.steps) {
        expect(step.choices.length).toBeGreaterThan(0);
        expect(step.choices.length).toBeLessThanOrEqual(4);
        const ids = step.choices.map(c => c.id);
        expect(new Set(ids).size).toBe(ids.length);
        if (step.suggested) expect(ids).toContain(step.suggested);
        for (const c of step.choices) {
          expect(c.label).toMatch(/\S/);
          expect(c.icon).toBeTruthy();
        }
      }
    }
  }
});

for (const game of games) {
  for (const activity of game.activities) {
    const path = key(game, activity);
    test(path + ': touch, resume each step, finish and keep one receipt', async ({ page }) => {
      const errors = [];
      page.on('pageerror', error => errors.push(error.message));
      await openGame(page, game, activity);
      const coins = testId(page, 'coins');
      await expect(coins).toHaveText('0');
      const picks = [];
      for (const [index, step] of activity.steps.entries()) {
        const selected = game.id === 'treasure-shop' && index === activity.steps.length - 1
          ? step.choices.find(c => c.cost === 0) : pick(step);
        expect(selected).toBeTruthy();
        picks.push(selected.id);
        await playStep(page, activity, index, selected);
        if (index + 1 < activity.steps.length) {
          await expect(coins).toHaveText('0');
          await page.reload();
          await loaded(page, index + 1);
          const world = await visit(page);
          expect(world.drafts[path].picks).toEqual(picks);
          expect(world.creations).toHaveLength(0);
          await expect(coins).toHaveText('0');
        }
      }
      const reward = game.id === 'treasure-shop' ? 0 : activity.reward ?? 5;
      await expect(testId(page, 'celebration')).toBeVisible();
      await expect(coins).toHaveText(String(reward));
      await page.reload();
      await loaded(page, activity.steps.length);
      await expect(testId(page, 'celebration')).toBeHidden();
      await expect(coins).toHaveText(String(reward));
      const world = await visit(page);
      expect(world.coins).toBe(reward);
      expect(world.creations).toHaveLength(1);
      expect(world.creations[0]).toMatchObject({ key: path, picks, reward });
      if (game.id === 'treasure-shop') expect(world.owned).toContain(path + '/' + picks.at(-1));
      expect(errors).toEqual([]);
    });
  }
}

const vet = byId('pet-vet');
const paw = vet.activities[0];
const finalTool = pick(paw.steps[1]);
async function cleaned(page) {
  await openGame(page, vet);
  await playStep(page, paw, 0);
}

test('offline reload, drag assist, keyboard and reversible treatment', async ({ page, context }) => {
  await page.setViewportSize({ width: 1180, height: 820 });
  await openGame(page, vet);
  await page.evaluate(() => navigator.serviceWorker.ready.then(() => true));
  const first = choice(page, pick(paw.steps[0]).id);
  await first.dragTo(testId(page, 'stage'));
  await loaded(page, 1);
  await testId(page, 'undo').press('Enter');
  await loaded(page, 0);
  await playStep(page, paw, 0, pick(paw.steps[0]), true);
  await context.setOffline(true);
  await page.reload();
  await loaded(page, 1);
  await playStep(page, paw, 1, finalTool, true);
  await page.reload();
  await loaded(page, 2);
  await expect(testId(page, 'coins')).toHaveText('5');
  await expect(testId(page, 'celebration')).toBeHidden();
});

test('two tabs finishing the same run share a single durable payout', async ({ page, context }) => {
  await cleaned(page);
  const other = await context.newPage();
  await other.goto(page.url());
  await loaded(other, 1);
  await Promise.all([page, other].map(p => choice(p, finalTool.id).evaluate(el => el.click())));
  await expect.poll(async () => (await visit(page)).coins).toBe(5);
  for (const p of [page, other]) {
    await p.reload();
    await loaded(p, 2);
    await expect(testId(p, 'coins')).toHaveText('5');
    expect((await visit(p)).creations).toHaveLength(1);
  }
});

test('a failed payout never celebrates or destroys the last checkpoint', async ({ page }) => {
  await cleaned(page);
  await page.evaluate(() => {
    const write = IDBObjectStore.prototype.put;
    IDBObjectStore.prototype.put = function (value, key) {
      const request = write.call(this, value, key);
      if (key === 'world' && value.coins > 0) this.transaction.abort();
      return request;
    };
  });
  await choice(page, finalTool.id).tap();
  await expect(page.getByRole('dialog')).toBeVisible();
  await expect(testId(page, 'celebration')).toBeHidden();
  await page.reload();
  await loaded(page, 1);
  expect((await visit(page)).coins).toBe(0);
  await playStep(page, paw, 1);
  await expect(testId(page, 'coins')).toHaveText('5');
});

test('replay and undo never erase a finished creation or reissue its reward', async ({ page }) => {
  await cleaned(page);
  await playStep(page, paw, 1);
  const first = (await visit(page)).creations[0];
  await testId(page, 'again').tap();
  await loaded(page, 0);
  await playStep(page, paw, 0);
  await testId(page, 'undo').tap();
  await loaded(page, 0);
  await page.reload();
  await loaded(page, 0);
  expect((await visit(page)).creations).toEqual([first]);
  await expect(testId(page, 'coins')).toHaveText('5');
});

test('shop debit and ownership commit together and survive reload', async ({ page }) => {
  await cleaned(page);
  await playStep(page, paw, 1);
  const shop = byId('treasure-shop'), shelf = shop.activities[0];
  await openGame(page, shop);
  await playStep(page, shelf, 0);
  const paid = shelf.steps[1].choices.find(c => c.cost === 5);
  expect(paid).toBeTruthy();
  await playStep(page, shelf, 1, paid);
  await page.reload();
  await loaded(page, 2);
  const world = await visit(page);
  expect(world.coins).toBe(0);
  expect(world.owned.filter(id => id === key(shop, shelf) + '/' + paid.id)).toHaveLength(1);
  expect(world.creations).toHaveLength(2);
  expect(world.creations[1]).toMatchObject({ key: key(shop, shelf), cost: 5, reward: 0 });
});

test('corrupt current record stays untouched until a caregiver chooses backup', async ({ page }) => {
  await cleaned(page);
  await playStep(page, paw, 1);
  const backup = await visit(page, 'backup');
  expect(backup).toBeTruthy();
  await visit(page, 'damage');
  await page.reload();
  await expect(testId(page, 'recover')).toBeVisible();
  expect(await visit(page)).toEqual({ damaged: true });
  await testId(page, 'recover').click();
  await answer(page);
  await expect.poll(async () => (await visit(page)).coins).toBe(backup.coins);
  const restored = await visit(page);
  expect(restored.creations).toEqual(backup.creations);
  expect(restored.drafts).toEqual(backup.drafts);
});

test('photo export stays behind a caregiver gate', async ({ page }) => {
  const dress = byId('dress-up'), photo = dress.activities.find(a => a.id === 'photo');
  await openGame(page, dress, photo);
  for (const i of photo.steps.keys()) await playStep(page, photo, i);
  const files = [];
  page.on('download', d => files.push(d.suggestedFilename()));
  await testId(page, 'photo').click();
  await expect(testId(page, 'gate-answer')).toBeVisible();
  await testId(page, 'gate-answer').fill('9999');
  await testId(page, 'gate-confirm').click();
  await expect(testId(page, 'gate-answer')).toBeVisible();
  expect(files).toEqual([]);
  const download = page.waitForEvent('download');
  await answer(page);
  expect((await download).suggestedFilename()).toMatch(/\.png$/i);
  expect(files).toHaveLength(1);
});
