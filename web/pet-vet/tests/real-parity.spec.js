import { expect, test } from '@playwright/test';
import { createHash } from 'node:crypto';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import sharp from 'sharp';
import { current, scene, id, bake } from './real-fixtures.js';

test.use({ viewport: { width: 1024, height: 768 }, deviceScaleFactor: 1, hasTouch: true });

const output = resolve(process.env.GLIMMIE_PROOF === '1' ? 'proof/real' : 'test-results/real');
const refs = {
  'pet-vet': {
    title:'Pet Vet', state:'Kitty exam  /  sprained left paw and right-side scrape  /  0 of 2 healed',
    file:'petvet-2-exam.jpg', sha:'862f8ea77c3b51bbeb22047f30cf169f9c8a0f02622d41ca419fb2f964643591',
  },
  bakery: {
    title:'Bakery', state:'Cupcake  /  empty mixing bowl  /  Bear wants pistachio cake, mint icing and flower',
    file:'bakery-3-mix.jpg', sha:'4e73ef208f95de56723f8172545db092fc2927b43eec28d7e1345ae7fc832142',
  }
};

async function capture(page, name) {
  // The game can accept a tap while a CSS plate or external SVG symbol is
  // still streaming. Wait for the actual visible layers, not just the buttons.
  await page.waitForFunction(() => [...document.querySelectorAll('svg use')].every(n => {
    if (!n.closest('svg')?.getClientRects().length) return true;
    const bounds = n.getBBox();
    return bounds.width > 0 && bounds.height > 0;
  }), null, {timeout: 12000});
  await page.evaluate(async () => {
    await document.fonts.ready;
    await Promise.all([...document.images].filter(img => img.src).map(img => img.decode()));
    const plates = new Set([...document.querySelectorAll('.v-scene,.bk-scene,.bk-awning')]
      .map(el => getComputedStyle(el).backgroundImage.match(/url\(["']?([^"')]+)/)?.[1])
      .filter(Boolean));
    await Promise.all([...plates].map(async src => {
      const image = new Image();
      image.src = src;
      await image.decode();
    }));
    await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)));
  });
  await page.waitForLoadState('networkidle');
  await mkdir(output, {recursive:true});
  const web = await page.screenshot({ type:'jpeg', quality:95, path:resolve(output, name + '.jpg') });
  expect(web.length).toBeGreaterThan(10000);
  return web;
}

// Do not generate a native facsimile. Authenticated, existing simulator pixels
// only, with letterboxing removed, no repainting or graphic overlays.
async function compare(game, web) {
  const { title, state, file, sha } = refs[game];
  const bytes = await readFile(resolve('../../docs/screenshots', file));
  expect(createHash('sha256').update(bytes).digest('hex')).toBe(sha);
  const original = await sharp(bytes).metadata();
  expect([original.width, original.height]).toEqual([1050,1400]);
  const native = await sharp(bytes).extract({left:0,top:306,width:1050,height:788})
    .resize(1024,768,{fit:'contain',background:'#fff7eb'}).png().toBuffer();
  const labels = Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="2120" height="1004">
    <g font-family="Arial, sans-serif" fill="#3d365d">
      <text x="24" y="54" font-weight="bold" font-size="42">Glimmie  /  ${title}</text>
      <text x="24" y="100" font-size="29">${state}</text>
      <text x="24" y="156" font-weight="bold" font-size="31" fill="#8A3D26">Historical simulator, not current native</text>
      <text x="1072" y="156" font-weight="bold" font-size="31" fill="#126D62">Web  /  Chromium</text>
      <text x="24" y="980" font-size="24">2026-11-19 · e06a997 · ${file} · black bars trimmed</text>
      <text x="1072" y="980" font-size="24">1024 × 768 · live web · second pass · astra/browser-real</text>
    </g></svg>`);
  await sharp({create:{width:2120,height:1004,channels:3,background:'#fff7eb'}})
    .composite([{input:labels,left:0,top:0},{input:native,left:24,top:176},{input:web,left:1072,top:176}])
    .jpeg({quality:92,mozjpeg:true}).toFile(resolve(output, game + '-comparison.jpg'));
}

test('real evidence: historical kitty exam with the same two untreated spots', async ({page}) => {
  await scene(page, 'pet-vet');
  await expect(id(page, 'vet-lobby')).toBeVisible();
  await capture(page,'pet-vet-lobby');
  await id(page,'patient-kitty').tap();
  await expect(id(page,'vet-exam')).toHaveAttribute('data-animal','kitty');
  const web = await capture(page,'pet-vet-exam');
  const visit = (await current(page)).games['pet-vet'].visits.kitty;
  expect(visit.spots).toHaveLength(2);
  expect(visit.spots).toEqual(expect.arrayContaining([
    expect.objectContaining({kind:'sprain',anchor:'pawL',stage:0}),
    expect.objectContaining({kind:'scrape',anchor:'sideR',stage:0})
  ]));
  expect(visit.spots.every(spot => !spot.progress)).toBe(true);
  await compare('pet-vet', web);
});

test('real evidence: empty cupcake bowl and historical Bear order at step zero', async ({page}) => {
  await scene(page,'bakery');
  await expect(page.locator('.bk')).toHaveAttribute('data-stage','counter');
  await capture(page,'bakery-counter');
  await bake(page,'make:cupcake').tap();
  await expect(page.locator('.bk')).toHaveAttribute('data-stage','mix');
  const web = await capture(page,'bakery-cupcake');
  const state = (await current(page)).games.bakery;
  expect(state).toMatchObject({stage:'mix',added:[],mixed:0,eggs:0,t:{kind:'cupcake'},
    order:{guest:0,kind:'cake',flavor:10,color:8,top:'flower'}});
  await compare('bakery',web);
});
