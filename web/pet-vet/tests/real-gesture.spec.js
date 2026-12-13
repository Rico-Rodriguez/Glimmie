import { test, expect } from '@playwright/test';
import { scene, id, current } from './real-fixtures.js';

test.use({viewport:{width:1024,height:768}, hasTouch:true});
const clinic = async page => (await current(page)).games['pet-vet'];
const mid = rect => ({x:rect.x + rect.width / 2, y:rect.y + rect.height / 2});

test('real hold gesture, partial reload and equivalent keyboard treatment',async ({page}) => {
  await scene(page,'pet-vet');
  await id(page,'patient-kitty').tap();
  const spot=id(page,'spot-0');
  await expect(spot).toHaveAttribute('data-tool','icepack');
  const tool = id(page,'tool-icepack');
  await expect(tool).toBeVisible();
  const from=mid(await tool.boundingBox()), to=mid(await spot.boundingBox());
  await page.mouse.move(from.x,from.y);
  await page.mouse.down();
  await page.mouse.move(to.x,to.y);
  // Intentionally hold for part, not all, of the native 1.2 second ice-pack action.
  await page.waitForTimeout(320);
  await page.mouse.up();
  await expect.poll(async () => (await clinic(page)).visits.kitty.spots[0].progress).toBeGreaterThan(0);
  const partial=(await clinic(page)).visits.kitty.spots[0];
  expect(partial.progress).toBeLessThan(1);
  expect(partial.stage).toBe(0);
  await page.reload();
  await expect(spot).toHaveAccessibleName(/ice pack/i);
  expect((await clinic(page)).visits.kitty.spots[0]).toEqual(partial);
  await spot.press('Enter');
  await expect(spot).toHaveAttribute('data-tool','wrap');
  expect((await clinic(page)).visits.kitty.spots[0].stage).toBe(1);
});

test('unfinished checkup can be swapped back without losing either visit',async ({page}) => {
  await scene(page,'pet-vet');
  await id(page,'patient-kitty').tap();
  await id(page,'spot-0').press('Enter');
  await expect(id(page,'spot-0')).toHaveAttribute('data-tool','wrap');
  const original = (await clinic(page)).visits.kitty;
  await id(page,'vet-new').tap();
  await id(page,'vet-close').tap();
  expect((await clinic(page)).visits.kitty).toEqual(original);
  await id(page,'vet-new').tap();
  await id(page,'vet-confirm').tap();
  await expect.poll(async () => (await clinic(page)).archive.length).toBe(1);
  const replacement = (await clinic(page)).visits.kitty;
  expect(replacement.id).not.toBe(original.id);
  await page.reload();
  await id(page,'vet-book').tap();
  await id(page,'past-0').tap();
  await expect.poll(async () => (await clinic(page)).visits.kitty.id).toBe(original.id);
  const restored=await clinic(page);
  expect(restored.visits.kitty).toEqual(original);
  expect(restored.archive[0].visit).toEqual(replacement);
  expect((await current(page)).coins).toBe(0);
});
