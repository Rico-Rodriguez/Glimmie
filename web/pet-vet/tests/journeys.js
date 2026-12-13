import { expect } from '@playwright/test';
import dress from '../src/games/dress-up.js';
import fairies from '../src/games/fairies.js';
import salon from '../src/games/salon.js';
import spa from '../src/games/spa.js';
import vet from '../src/games/pet-vet.js';
import bakery from '../src/games/bakery.js';
import tidy from '../src/games/tidy.js';
import garden from '../src/games/garden.js';
import aquarium from '../src/games/aquarium.js';
import iceCream from '../src/games/ice-cream.js';
import pizza from '../src/games/pizza.js';
import potion from '../src/games/potion-lab.js';
import stickers from '../src/games/sticker-book.js';
import shop from '../src/games/treasure-shop.js';

// Deliberately enumerate every route: accidentally dropping a game is a failure.
export const games = [dress, fairies, salon, spa, vet, bakery, tidy, garden,
  aquarium, iceCream, pizza, potion, stickers, shop];
export const byId = id => games.find(game => game.id === id);
export const key = (game, activity) => game.id + '/' + activity.id;
export const testId = (page, id) => page.getByTestId(id);
export const choice = (page, id) => testId(page, 'choice-' + id);
export const pick = step => step.choices.find(c => c.id === step.suggested) ?? step.choices[0];

export async function loaded(page, number) {
  await expect(testId(page, 'play')).toHaveAttribute('data-step', String(number));
  await expect(testId(page, 'home')).toBeVisible();
}

// Drive real pages, including drawer pagination, not just the hash router.
export async function menu(page, id) {
  const item = testId(page, id);
  for (let n = 0; n < 5; n++) {
    await expect(page.locator('[data-testid^="' + id.split('-')[0] + '-"]:visible').first()).toBeVisible();
    if (await item.isVisible()) {
      await expect(item).toHaveAccessibleName(/\S/);
      await item.tap();
      return;
    }
    await testId(page, 'next-page').tap();
  }
  throw new Error('Menu cannot reach ' + id);
}

export async function openGame(page, game, activity = game.activities[0]) {
  await page.goto('/');
  await menu(page, 'game-' + game.id);
  if (game.activities.length > 1) await menu(page, 'activity-' + activity.id);
  await expect(page).toHaveURL(url => url.hash === '#/' + key(game, activity));
  await loaded(page, 0);
}

export async function playStep(page, activity, index, selected = pick(activity.steps[index]), keyboard = false) {
  const button = choice(page, selected.id);
  await expect(button).toHaveRole('button');
  await expect(button).toHaveAccessibleName(/\S/);
  await expect(button).toBeEnabled();
  await expect(button).toBeInViewport();
  if (keyboard) await button.press('Enter');
  else await button.tap();
  await loaded(page, index + 1);
}

// Read the real backing store separately from the HUD to detect cosmetic progress.
export function visit(page, operation = 'read') {
  return page.evaluate(async operation => {
    const db = await new Promise((resolve, reject) => {
      const opening = indexedDB.open('glimmie-pet-vet');
      opening.onsuccess = () => resolve(opening.result);
      opening.onerror = () => reject(opening.error);
    });
    try {
      return await new Promise((resolve, reject) => {
        const write = operation === 'damage';
        const tx = db.transaction('visit', write ? 'readwrite' : 'readonly');
        const store = tx.objectStore('visit');
        if (write) store.put({ damaged: true }, 'world');
        const request = store.get(operation === 'backup' ? 'world-backup' : 'world');
        tx.oncomplete = () => resolve(request.result);
        tx.onabort = () => reject(tx.error);
      });
    } finally {
      db.close();
    }
  }, operation);
}

export async function answer(page) {
  const question = await page.locator('#question').innerText();
  const parts = question.match(/(\d+)\s*([+×*−-])\s*(\d+)/);
  expect(parts, 'Caregiver gate needs a legible arithmetic prompt').not.toBeNull();
  const [, left, operator, right] = parts;
  const a = Number(left), b = Number(right);
  const result = operator === '+' ? a + b : /[-−]/.test(operator) ? a - b : a * b;
  await testId(page, 'gate-answer').fill(String(result));
  await testId(page, 'gate-confirm').click();
}
