import { expect } from '@playwright/test';

export const id = (page, name) => page.getByTestId(name);
export const bake = (page, value) => page.locator('[data-bake="' + value + '"]');

export async function scene(page, game) {
  await page.goto('/');
  const card = id(page,'game-' + game);
  await expect(page.locator('[data-testid^="game-"]').first()).toBeVisible();
  for(let turn=0;turn<3&&!await card.isVisible();turn++){
    const next=id(page,'next-page');
    if(!await next.isVisible())break;
    await next.tap();
  }
  await expect(card).toBeVisible();
  await card.tap();
  await expect(page).toHaveURL(url => url.hash === '#/' + game);
}

// Inspect the actual committed record separately from browser pixels.
export function current(page, name = 'current', damage = false) {
  return page.evaluate(({name,damage}) => new Promise((resolve,reject) => {
    const req = indexedDB.open('glimmie-real-v1');
    req.onerror = () => reject(req.error);
    req.onsuccess = () => {
      const db = req.result;
      const tx = db.transaction('saves', damage ? 'readwrite' : 'readonly');
      const store = tx.objectStore('saves');
      if (damage) store.put({ damaged:true }, name);
      const read = store.get(name);
      tx.oncomplete = () => { db.close(); resolve(read.result); };
      tx.onabort = () => { db.close(); reject(tx.error); };
    };
  }), {name,damage});
}
