import {test,expect} from '@playwright/test';
test.use({viewport:{width:1024,height:768},hasTouch:true});
test('browse, save shelf, reject overspend and keep zero balance',async({page})=>{
  await page.goto('/#/treasure-shop');
  await expect(page.getByTestId('treasure-shop-ready')).toBeVisible();
  const nav=page.getByRole('navigation',{name:'Game shelves'});
  const next=()=>nav.getByLabel('Next shelves').tap();
  for(let i=0;i<3;i++){
    await expect(nav.locator('[aria-pressed]')).toHaveCount(4);
    expect(await nav.evaluate(el=>el.scrollWidth<=el.clientWidth)).toBe(true);
    await next();
  }
  await expect(nav.getByLabel('Tidy shelf')).toBeVisible();
  await nav.getByLabel('Previous shelves').press('Enter');
  await page.getByLabel('Pizza shelf').tap();
  await page.getByRole('button',{name:/Star cutter, Pizza/}).tap();
  await expect(page.getByRole('status').filter({hasText:'8 more'})).toBeVisible();
  await expect(page.getByRole('button',{name:/Buy Star/})).toHaveCount(0);
  await page.reload();await expect(page.getByLabel('Pizza shelf')).toHaveAttribute('aria-pressed','true');
  await expect(page.getByTestId('shop-coins')).toContainText('0');
  await page.screenshot({path:'test-results/treasure-shop.jpg',quality:90});
});
test('buy once with actual discovery coins, reload, then jump into Pizza',async({page})=>{
  const tap=name=>page.getByRole('button',{name,exact:true}).tap();
  await page.goto('/#/potion-lab');await tap('Fairy rose');await tap('Star glitter');
  await expect(page.getByTestId('potion-coins')).toContainText('4');
  await tap('Drain the pot');await tap('Mermaid wave');await tap('Other ingredients');await tap('Bubble berry');
  await expect(page.getByTestId('potion-coins')).toContainText('8');
  await page.goto('/#/treasure-shop');await tap('Next shelves');await tap('Next shelves');await tap('Pizza shelf');await tap('Star cutter, Pizza, 8 coins');
  await tap('Buy Star cutter for 8 play coins');await expect(page.getByLabel('Play Pizza')).toBeVisible();
  await page.reload();await expect(page.getByTestId('shop-coins')).toContainText('0');
  await tap('Star cutter, Pizza, owned');await tap('Play Pizza');
  await expect(page.getByTestId('pizza-ready')).toBeVisible();
});
