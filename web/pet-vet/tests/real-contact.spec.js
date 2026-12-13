import {test,expect} from '@playwright/test';
import {current,id,scene,bake} from './real-fixtures.js';

test.use({viewport:{width:1024,height:768},hasTouch:true});
const center=async locator=>{
  await expect(locator).toBeVisible();
  const r=await locator.boundingBox();
  return {x:r.x+r.width/2,y:r.y+r.height/2};
};
const puppy=async page=>(await current(page)).games['pet-vet'].visits.puppy.spots;

test('Pet Vet: native landscape stage geometry and actual Kitty hit locations',async({page})=>{
  await scene(page,'pet-vet');
  await id(page,'patient-kitty').tap();
  await expect(id(page,'vet-exam')).toHaveAttribute('data-animal','kitty');
  // VetLayout uses k=.86, bottom margin 50, GameChromeLayout.height 834.
  // These are coordinates of the 600 x 660 frame, NOT the opaque fur bounds.
  const frame=await page.locator('.v-frame canvas').boundingBox();
  const unit=768/834, scale=.86*unit;
  expect(Math.abs(frame.height-660*scale)).toBeLessThan(1);
  expect(Math.abs(frame.width-600*scale)).toBeLessThan(1);
  expect(Math.abs(frame.x+frame.width/2-512)).toBeLessThan(1);
  expect(Math.abs(frame.y+frame.height+50*unit-768)).toBeLessThan(1);
  for(const [index,x,y] of [[0,222,505],[1,400,455]]){
    const spot=id(page,'spot-'+index),button=await center(spot);
    expect(Math.hypot(button.x-frame.x-scale*x,button.y-frame.y-scale*y)).toBeLessThan(2);
    const hit=await page.evaluate(p=>document.elementFromPoint(p.x,p.y)?.closest('button')?.dataset.testid,button);
    expect(hit).toBe('spot-'+index);
  }
  for(const rack of await page.locator('.v-rack').all()){
    const rect=await rack.boundingBox();
    expect(rect.x+rect.width<=frame.x||rect.x>=frame.x+frame.width).toBe(true);
  }
});

async function begin(page,tool,target) {
  const from=await center(tool);
  await page.mouse.move(from.x,from.y);
  await page.mouse.down();
  await page.mouse.move(target.x,target.y);
}

test('Pet Vet: short brush motion leaves partial work, then one continuous sweep clears both leaves',async({page})=>{
  await scene(page,'pet-vet');
  await id(page,'patient-puppy').tap();
  const brush=id(page,'tool-brush');
  const left=id(page,'spot-0'),right=id(page,'spot-1');
  for(const spot of [left,right])await expect(spot).toHaveAttribute('data-tool','brush');
  const a=await center(left);
  await begin(page,brush,a);
  // Cropped tool images have different tips. Compare the actual rendered origin to the pointer,
  // not the box center; a centered image would put the bristles in the wrong place.
  const ghost=page.locator('.v-drag').last();
  await expect(ghost).toBeVisible();
  const tip=await ghost.evaluate(el=>{
    const box=el.getBoundingClientRect();
    const [x,y]=getComputedStyle(el).transformOrigin.split(' ').map(parseFloat);
    return {x:box.left+x,y:box.top+y};
  });
  expect(Math.hypot(tip.x-a.x,tip.y-a.y)).toBeLessThan(3);
  await page.mouse.move(a.x,a.y+12,{steps:3});
  await page.mouse.up();
  await expect.poll(async()=>(await puppy(page))[0].progress).toBeGreaterThan(0);
  const partial=await puppy(page);
  expect(partial[0].stage).toBe(0);
  expect(partial[0].progress).toBeLessThan(1);
  expect(partial[1]).toMatchObject({stage:0,progress:0});
  await page.reload();
  await expect(left).toHaveAttribute('data-tool','brush');
  expect(await puppy(page)).toEqual(partial);
  const l=await center(left),r=await center(right);
  await begin(page,brush,l);
  for(const p of [l,r]){
    await page.mouse.move(p.x,p.y,{steps:5});
    for(const y of [30,-30,30,-30])await page.mouse.move(p.x,p.y+y,{steps:4});
  }
  await page.mouse.up();
  await expect.poll(async()=>(await puppy(page)).slice(0,2).map(s=>s.stage)).toEqual([1,1]);
  await page.reload();
  await expect(id(page,'spot-2')).toHaveAttribute('data-tool','tweezers');
  const after=await puppy(page);
  expect(after.slice(0,2).map(s=>s.stage)).toEqual([1,1]);
  expect(after.slice(2)).toEqual(partial.slice(2));
  expect((await current(page)).coins).toBe(0);
});

test('Bakery: short flour pour resumes at the same dose; four live choices stay outside the bowl',async({page})=>{
  await scene(page,'bakery');
  await bake(page,'make:cupcake').tap();
  const tile=bake(page,'add:flour');
  await expect(tile).toBeVisible();
  const target=page.locator('.bk-work svg').first();
  const bowl=await center(target);
  const frame=await target.boundingBox();
  const choices=page.locator('[data-bake^="add:"]:visible');
  await expect(choices).toHaveCount(4);
  for(const item of await choices.all()){
    const r=await item.boundingBox();
    expect(r.x>=frame.x+frame.width||r.x+r.width<=frame.x||
        r.y>=frame.y+frame.height||r.y+r.height<=frame.y).toBe(true);
  }
  await begin(page,tile,bowl);
  await page.waitForTimeout(170);
  await page.mouse.up();
  const read=async()=>(await current(page)).games.bakery;
  await expect.poll(async()=>(await read()).pours.flour).toBeGreaterThan(0);
  const before=await read();
  expect(before.pours.flour).toBeLessThan(1);
  expect(before.added).not.toContain('flour');
  await page.reload();
  await expect(tile).toBeVisible();
  expect((await read()).pours.flour).toEqual(before.pours.flour);
  await tile.press('Enter');
  await expect.poll(async()=>(await read()).added).toEqual(['flour']);
  await expect(choices).toHaveCount(4);
  await expect(bake(page,'add:butter')).toBeVisible();
  expect((await current(page)).coins).toBe(0);
});
