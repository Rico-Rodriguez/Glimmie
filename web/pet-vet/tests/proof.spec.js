import { test, expect } from '@playwright/test';
import { mkdir, writeFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import sharp from 'sharp';
import { games, openGame, playStep, testId } from './journeys.js';

// Every panel is a raw Chromium viewport. Only the sheet supplies captions.
test.use({ hasTouch: true, viewport: { width: 1180, height: 820 },
  deviceScaleFactor: 1, reducedMotion: 'reduce' });

const width = 536, height = 372, gutter = 26, caption = 53, top = 120;
const sheetWidth = (width + gutter) * 3 + gutter;
const sheetHeight = top + 5 * (height + caption + gutter);
const safe = value => value.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

async function sheet(shots) {
  const surfaces = [];
  let labels = '<text x="26" y="54" font-size="38" font-weight="700">Glimmie</text>' +
    '<text x="26" y="90" font-size="21">Sunlit Storybook · Home and 14 playable games</text>' +
    '<text x="' + (sheetWidth - gutter) + '" y="87" text-anchor="end" font-size="18">Chromium · 1180 × 820</text>';
  for (const [n, shot] of shots.entries()) {
    const left = gutter + n % 3 * (width + gutter);
    const y = top + Math.floor(n / 3) * (height + caption + gutter);
    const input = await sharp(shot.buffer).resize(width, height, { fit: 'contain', background: '#fff6df' }).toBuffer();
    surfaces.push({ input, left, top: y });
    labels += '<text x="' + (left + 2) + '" y="' + (y + height + 33) +
      '" font-size="23" font-weight="700">' + safe(shot.title) + '</text>';
  }
  const svg = '<svg xmlns="http://www.w3.org/2000/svg" width="' + sheetWidth +
    '" height="' + sheetHeight + '"><g font-family="Arial, sans-serif" fill="#48375e">' +
    labels + '</g></svg>';
  surfaces.push({ input: Buffer.from(svg), left: 0, top: 0 });
  return sharp({ create: { width:sheetWidth, height:sheetHeight, channels:3, background:'#fff6df' } })
    .composite(surfaces).jpeg({ quality: 90, mozjpeg: true }).toBuffer();
}

test('proof: home plus 14 actual scenes and labeled contact sheet', async ({ page }) => {
  test.setTimeout(180_000);
  const shots = [];
  const bad = [];
  page.on('pageerror', error => bad.push(error.message));
  page.on('response', r => { if (!r.ok() && r.status() !== 304) bad.push(r.url() + ': ' + r.status()); });
  async function capture(id, title) {
    await page.evaluate(async () => {
      await document.fonts.ready;
      await Promise.all([...document.images].map(img => img.decode().catch(() => {})));
      await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)));
    });
    const buffer = await page.screenshot({ type: 'jpeg', quality: 92, animations: 'disabled' });
    expect(buffer.length).toBeGreaterThan(10_000);
    shots.push({ id, title, buffer });
  }
  await page.goto('/');
  await expect(page.locator('[data-testid^="game-"]:visible').first()).toBeVisible();
  await capture('home', 'Home');
  for (const game of games) {
    const activity = game.activities[0];
    await openGame(page, game, activity);
    // Capture a playable state with a visible initial creation, not the success overlay.
    if (activity.steps.length > 1) await playStep(page, activity, 0);
    await expect(testId(page, 'stage')).toBeVisible();
    await expect(page.locator('[data-testid^="choice-"]:visible').first()).toBeVisible();
    await capture(game.id, game.title);
  }
  expect(shots).toHaveLength(15);
  expect(bad).toEqual([]);
  const contact = await sheet(shots);
  const directory = resolve(process.env.GLIMMIE_PROOF === '1' ? 'proof' : 'test-results/proof');
  await mkdir(directory, { recursive: true });
  for (const shot of shots) await writeFile(resolve(directory, shot.id + '.jpg'), shot.buffer);
  await writeFile(resolve(directory, 'contact-sheet.jpg'), contact);
});
