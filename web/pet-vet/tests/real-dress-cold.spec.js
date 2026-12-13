import {test,expect} from '@playwright/test';
import sharp from 'sharp';
import {current,scene} from './real-fixtures.js';

test.use({viewport:{width:1024,height:834},hasTouch:true});
const state=async page=>(await current(page)).games['dress-up'];
const button=(page,name)=>page.getByRole('button',{name,exact:true});
const art=page=>page.locator('canvas[data-art-ready=true]');
async function open(page){
  await scene(page,'dress-up');
  await expect(art(page)).toBeVisible({timeout:15000});
}
async function reload(page,room){
  await expect(art(page)).toHaveAttribute('data-saved','true');
  const before=await current(page);
  expect(before.games['dress-up'].room).toBe(room);
  await page.reload();
  await expect(art(page)).toBeVisible({timeout:15000});
  await expect(button(page,room)).toHaveAttribute('aria-pressed','true');
  const after=await current(page);
  expect(after.games['dress-up']).toEqual(before.games['dress-up']);
  expect(after.coins).toBe(before.coins);
  expect(after.receipts).toEqual(before.receipts);
}

test('Dress Up: keep nail, makeup, pet, playhouse, stage picture, runway and photo on cold reload',async({page})=>{
  test.setTimeout(100000);
  await open(page);
  const tap=name=>button(page,name).tap();
  const touch=(x,y)=>art(page).tap({position:{x,y}});
  await tap('d_aline');
  await expect.poll(async()=>(await state(page))?.look.wear.dress).toBe('d_aline');
  await reload(page,'closet');
  await tap('nails');await touch(512,214);
  await expect.poll(async()=>(await state(page)).look.nails[2].length).toBe(1);
  await reload(page,'nails');
  await tap('makeup');await touch(510,475);
  await expect.poll(async()=>(await state(page)).look.face.length).toBe(1);
  await reload(page,'makeup');
  await tap('pets');
  for(let i=1;i<=3;i++){
    await touch(512,417);
    await expect.poll(async()=>(await state(page)).affection).toBe(i);
  }
  await reload(page,'pets');
  expect((await state(page)).finds).toContain('petBestie');
  await tap('playhouse');await tap('tea');
  await tap('Save picture');
  await expect.poll(async()=>(await state(page)).gallery.length).toBe(1);
  const original=await current(page);
  expect(original.coins).toBe(3);
  await reload(page,'playhouse');
  await expect(button(page,'tea')).toHaveAttribute('aria-pressed','true');
  await tap('Save picture');await tap('runway');await tap('Walk runway');
  await expect.poll(async()=>(await state(page)).paid.length).toBe(1);
  const judged=await current(page);
  expect(Object.keys(judged.receipts)).toHaveLength(2);
  await reload(page,'runway');
  await tap('photo');await touch(390,410);
  await expect.poll(async()=>(await state(page)).look.stickers.length).toBe(1);
  await tap('Save picture');
  await expect.poll(async()=>(await state(page)).gallery.length).toBe(2);
  await reload(page,'photo');
  await tap('Save picture');await tap('gallery');
  await expect.poll(async()=>(await state(page)).room).toBe('gallery');
  const final=await current(page);
  expect(final.games['dress-up'].gallery).toHaveLength(2);
  expect(final.games['dress-up'].gallery[0]).toEqual(original.games['dress-up'].gallery[0]);
  expect(final.coins).toBe(judged.coins+2);
  expect(Object.keys(final.receipts)).toHaveLength(3);
});

test('Dress Up: wrong grown-up answer produces no file; correct answer downloads a real PNG',async({page})=>{
  await open(page);
  await button(page,'photo').tap();
  const download=button(page,'Grown-up download');
  const files=[];
  page.on('download',file=>files.push(file.suggestedFilename()));
  page.once('dialog',async d=>d.accept('0'));
  await download.press('Enter');
  await expect(page.locator('.at-badge')).toContainText('Not downloaded');
  expect(files).toEqual([]);
  page.once('dialog',async d=>{
    const [a,b]=d.message().match(/\d+/g).map(Number);
    await d.accept(String(a+b));
  });
  const next=page.waitForEvent('download');
  await download.press('Enter');
  const file=await next;
  await expect(page.locator('.at-badge')).toContainText('PNG download started');
  expect(files).toEqual(['Glimmie-dress-up.png']);
  const image=sharp(await file.path());
  expect((await image.metadata()).format).toBe('png');
  expect((await image.stats()).entropy).toBeGreaterThan(2);
  expect((await current(page)).coins).toBe(0);
});
