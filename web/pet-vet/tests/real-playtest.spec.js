import {test,expect} from '@playwright/test';
import {current} from './real-fixtures.js';

test.use({viewport:{width:844,height:390},hasTouch:true,reducedMotion:'reduce'});
const action=(page,key)=>page.locator('[data-do="'+key+'"]');

test('Tidy places a tapped piece at its actual outline away from the board centre',async({page})=>{
  await page.goto('/#/tidy');
  for(const key of ['classic','level:0','pick:0'])await action(page,key).tap();
  const target=await page.locator('.td-hot').boundingBox();
  const board=await action(page,'spot').boundingBox();
  const tools=await page.locator('.sn-tools').boundingBox();
  expect(board.x).toBeGreaterThan(0);
  expect(board.x+board.width).toBeLessThan(tools.x);
  const x=target.x+target.width/2,y=target.y+target.height/2;
  expect(Math.hypot((x-board.x)/board.width*760-380,(y-board.y)/board.height*500-250)).toBeGreaterThan(80);
  await page.touchscreen.tap(x,y);
  await expect(page.locator('.sn-note')).toContainText('1 /');
  await page.reload();
  await expect(page.locator('.sn-note')).toContainText('1 /');
});

test('Aquarium fish receive the tap even where the glass is dirty',async({page})=>{
  await page.goto('/#/aquarium');
  // The fish swims continuously. Tap where it is drawn without waiting for stability.
  const fish=await action(page,'swim:4').boundingBox();
  await page.touchscreen.tap(fish.x+fish.width/2,fish.y+fish.height/2);
  await expect(action(page,'swim:4')).toHaveClass(/aq-fed/);
  expect((await current(page)).games.aquarium.feeds).toBe(1);
});

test('Ice Cream fits clear and serve at phone height without scrolling',async({page})=>{
  await page.goto('/#/ice-cream');
  await action(page,'scoop:2').tap();
  for(const key of ['serve','clear','tops']){
    await expect(action(page,key)).toBeInViewport({ratio:0.99});
  }
  await action(page,'tops').tap();
  await expect(page.locator('.sn-note')).toHaveText('Choose a topping');
  await page.getByRole('button',{name:'More',exact:true}).tap();
  await action(page,'top:4').tap();
  await expect(page.locator('.sn-note')).toHaveText('Tap the heart to serve');
  await action(page,'clear').tap();
  await action(page,'keep').tap();
  await action(page,'serve').tap();
  await expect(action(page,'next')).toBeVisible();
});

test('Recipe book is modal and Escape returns to the lab',async({page})=>{
  await page.goto('/#/potion-lab');
  await page.getByLabel('Recipe book',{exact:true}).tap();
  await expect(page.getByRole('dialog')).toBeVisible();
  await page.keyboard.press('Escape');
  await expect(page.getByRole('dialog')).toHaveCount(0);
  await page.getByLabel('Fairy rose',{exact:true}).tap();
  await expect(page.locator('[data-pl="add:0"] b')).toHaveText('1');
});

test('Shop arrows cross both ends and a direct room link returns to the right drawer',async({page})=>{
  await page.goto('/#/treasure-shop');
  await page.getByLabel('Earlier treasures').tap();
  await expect(page.locator('footer span')).toHaveText('8 / 8');
  await page.getByLabel('More treasures').tap();
  await expect(page.locator('footer span')).toHaveText('1 / 8');
  await page.getByLabel('Home',{exact:true}).tap();
  await expect(page.getByTestId('game-treasure-shop')).toBeVisible();
  await page.keyboard.press('Tab');
  await page.keyboard.press('ArrowRight');
  await expect(page.getByTestId('game-pet-vet')).toBeVisible();
});

test('A delayed room cannot replace the drawer after Back',async({page})=>{
  let resume;
  const held=new Promise(resolve=>{resume=resolve});
  await page.route('**/sticker-book/book.json',async route=>{await held;await route.continue()});
  await page.goto('/');
  await page.getByLabel('Previous rooms').tap();
  const request=page.waitForRequest('**/sticker-book/book.json');
  await page.getByTestId('game-sticker-book').tap();
  await request;
  await page.goBack();
  await expect(page.getByTestId('game-sticker-book')).toBeVisible();
  const response=page.waitForResponse('**/sticker-book/book.json');
  resume();
  await (await response).finished();
  await page.evaluate(()=>new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done))));
  await expect(page.getByTestId('game-sticker-book')).toBeVisible();
  await expect(page.locator('#protection')).not.toBeVisible();
});
