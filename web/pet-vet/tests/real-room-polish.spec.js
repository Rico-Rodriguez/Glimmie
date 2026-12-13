import {test,expect} from '@playwright/test';
import {current,id} from './real-fixtures.js';

test.use({viewport:{width:834,height:1112},hasTouch:true,reducedMotion:'reduce'});

const control=(page,key)=>page.locator('[data-do="'+key+'"]').first();
async function play(page,...keys){
  for(const key of keys){
    await control(page,key).tap();
    await expect(page.locator('.sn[data-saving=true],.sn-warn,#protection[open]')).toHaveCount(0);
  }
}
const button=(page,name)=>page.getByRole('button',{name,exact:true});
async function tap(page,...names){
  for(const name of names)await button(page,name).tap();
}
async function twice(locator){
  await locator.evaluate(el=>{el.click();el.click();});
}
async function onScreen(locator){
  await expect(locator).toBeVisible();
  expect(await locator.evaluate(el=>{
    const r=el.getBoundingClientRect();
    return r.left>=0&&r.top>=0&&r.right<=innerWidth&&r.bottom<=innerHeight&&
      el.contains(document.elementFromPoint(r.x+r.width/2,r.y+r.height/2));
  })).toBe(true);
}

test('Garden | wrap colors, basket undo and a single delivered gift',async({page})=>{
  await page.goto('/#/garden');
  await play(page,'plot:0','page:1','seed:4','plot:0','plot:0');
  await expect(page.getByRole('status')).toContainText(/Pull|harvest/);
  await play(page,'plot:0','stand','use:0','undo','use:0','paper');
  const gift=page.locator('.gd-craft');
  const pink=await gift.screenshot();
  await play(page,'wrap:2');
  expect(await gift.screenshot()).not.toEqual(pink);
  await play(page,'style','wrap:3');
  await page.reload();
  await expect(control(page,'wrap:3')).toHaveClass(/sn-on/);
  await twice(control(page,'serve'));
  await play(page,'album','preview:0');
  expect((await gift.boundingBox()).height).toBeGreaterThan(200);
  const end=await current(page);
  expect(end.games.garden.sent).toMatchObject([{wrap:2,ribbon:3}]);
  expect(Object.values(end.receipts)).toEqual([3]);
});

test('Aquarium | keep a hatch slot, confirm a single return and clean once',async({page})=>{
  await page.goto('/#/aquarium');
  await play(page,'tools','tool:net','swim:0');
  await expect(page.locator('.aq')).toHaveAttribute('inert','');
  await play(page,'cancel','tools','page:1','tool:fish',...Array(16).fill('new:0'));
  await expect(page.getByRole('status')).toContainText('net');
  expect((await current(page)).games.aquarium.fish).toHaveLength(23);
  await play(page,'tap:0','tap:0','tap:0');
  await page.reload();
  const full=await current(page);
  await play(page,'tools','tool:net','net-swim:0','confirm','tools','tool:wiper','clean','clean');
  await expect(page.getByRole('status')).toHaveText('Glass is clean');
  await expect(control(page,'clean')).toHaveCount(0);
  const end=await current(page);
  expect(end.games.aquarium.fish).toEqual(full.games.aquarium.fish.slice(1));
  expect(end.games.aquarium.eggs).toHaveLength(0);
  expect(Object.values(end.receipts)).toEqual([3]);
});

test('Ice Cream | clear and serve are mutually exclusive, preserve the other drafts',async({page})=>{
  await page.goto('/#/ice-cream');
  await play(page,'scoop:2','tops','page:1','top:4','clear');
  await expect(control(page,'serve')).toHaveCount(0);
  await play(page,'keep','station:2','page:1',...Array(16).fill('fruit:5'));
  await expect(page.getByRole('status')).toContainText('room for fruit');
  await play(page,'page:0','fruit:0','blend','blend','pour','clear','reset','station:0');
  await onScreen(control(page,'clear'));
  await twice(control(page,'serve'));
  await play(page,'next');
  const end=await current(page);
  expect(end.games['ice-cream'].drafts[2].fruit).toEqual([]);
  expect(Object.values(end.receipts)).toEqual([5]);
});

test('Pizza | undo a spread or drag as one action after reload',async({page})=>{
  await page.goto('/#/pizza');
  await expect(button(page,'Undo')).toBeDisabled();
  await tap(page,'Roll dough','Roll dough','Roll dough','Spread tomato sauce');
  const board=page.locator('.pz-board');
  await expect(board.locator('.pz-food circle')).toHaveCount(13);
  const r=await board.boundingBox();
  await page.mouse.move(r.x+r.width*.24,r.y+r.height*.5);
  await page.mouse.down();
  await page.mouse.move(r.x+r.width*.76,r.y+r.height*.5,{steps:12});
  await page.mouse.up();
  await expect.poll(async()=> (await current(page)).games.pizza.dabs.length).toBeGreaterThan(14);
  await page.reload();
  await tap(page,'Undo');
  await expect(board.locator('.pz-food circle')).toHaveCount(13);
  await tap(page,'Undo');
  await expect(board.locator('.pz-food circle')).toHaveCount(0);
});

test('Potion Lab | modal recipes, empty pot and a full stand with a pending brew',async({page})=>{
  await page.goto('/#/potion-lab');
  await expect(button(page,'Bottle potion')).toBeDisabled();
  await tap(page,'Fairy rose','Undo last scoop');
  await expect(page.locator('.pl-pour')).toHaveCount(0);
  await tap(page,'Recipe book');
  await expect(page.locator('.pl-recipes:modal')).toBeVisible();
  await page.keyboard.press('Escape');
  await expect(button(page,'Recipe book')).toBeFocused();
  for(let i=0;i<5;i++)await tap(page,'Fairy rose','Stir','Bottle potion');
  await tap(page,'Fairy rose','Star glitter','Stir');
  await expect(button(page,'Bottle potion')).toBeDisabled();
  await expect(page.getByText('Give a potion')).toBeVisible();
  await page.reload();
  await button(page,'Give custom potion').first().tap();
  await tap(page,'Bottle potion');
  await twice(button(page,'Give love potion'));
  await expect(id(page,'potion-coins')).toContainText('7');
  expect(Object.values((await current(page)).receipts)).toEqual([4,3]);
});

test('Sticker Book | quick page turns persist and read stickers stay read',async({page})=>{
  await page.goto('/#/potion-lab');
  await tap(page,'Fairy rose','Star glitter');
  await expect(id(page,'potion-coins')).toContainText('4');
  await page.goto('/#/sticker-book');
  await expect(id(page,'sticker-love')).toHaveAccessibleName(/New/);
  await expect.poll(async()=> (await current(page)).games['sticker-book']?.leaf).toBe(0);
  const before=await current(page);
  await page.evaluate(()=>{
    document.querySelector('[data-testid="album-next"]').click();
    document.querySelector('[data-testid="album-previous"]').click();
  });
  await expect(id(page,'sticker-love')).toHaveAccessibleName('Love');
  await expect.poll(async()=> (await current(page)).rev).toBeGreaterThanOrEqual(before.rev+2);
  await page.reload();
  await expect(id(page,'sticker-love')).toHaveAccessibleName('Love');
  expect((await current(page)).receipts).toEqual(before.receipts);
});

test('Shop | portrait paging, empty shelf and preview focus',async({page})=>{
  await page.goto('/#/treasure-shop');
  for(const [width,height] of [[834,1112],[390,844]]){
    await page.setViewportSize({width,height});
    await onScreen(button(page,'More treasures'));
    await tap(page,'More treasures');
    await onScreen(page.locator('.ts-wares button').last());
    await tap(page,'Earlier treasures','Owned shelf','Next shelves','Browse treasures');
    await expect(button(page,'All shelf')).toHaveAttribute('aria-pressed','true');
    const offer=page.locator('.ts-wares button').first();
    await offer.tap();
    await tap(page,'Back to shelf');
    await expect(offer).toBeFocused();
  }
});

test('Shop | real discovery coins buy both Ice Cream effects once',async({page})=>{
  await page.goto('/#/potion-lab');
  for(const pair of [
    ['Fairy rose','Star glitter'],['Mermaid wave','Other ingredients','Bubble berry'],
    ['Frost flake','Other ingredients','Mermaid wave'],['Star glitter','Other ingredients','Sleepy lavender','Moonlight'],
    ['Sleepy lavender','Bubble berry'],['Dragon chili','Other ingredients','Star glitter','Boil']
  ])await tap(page,...pair,'Drain the pot');
  await expect(id(page,'potion-coins')).toContainText('24');
  await page.goto('/#/treasure-shop');
  await tap(page,'Next shelves','Next shelves','Ice Cream shelf');
  for(const [name,cost] of [['Unicorn cone',10],['Rainbow bingsu',12]]){
    await tap(page,name+', Ice Cream, '+cost+' coins');
    await twice(button(page,'Buy '+name+' for '+cost+' play coins'));
    await expect(button(page,'Play Ice Cream')).toBeVisible();
    if(cost===10)await tap(page,'Close');
  }
  await tap(page,'Play Ice Cream');
  await expect(page.locator('.ic-charm')).toBeVisible();
  await play(page,'station:3','snow');
  await page.reload();
  await expect(page.locator('.ic-rainbow')).toBeVisible();
  expect((await current(page)).coins).toBe(2);
});
