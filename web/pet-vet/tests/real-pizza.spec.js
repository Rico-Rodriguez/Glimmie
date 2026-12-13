import {test,expect} from '@playwright/test';
test.use({viewport:{width:1024,height:768},hasTouch:true});
test('spatial pizza survives reload and each customer pays once',async({page})=>{
  const tap=async name=>page.getByRole('button',{name,exact:true}).tap();
  await page.goto('/#/pizza');
  await expect(page.getByTestId('pizza-ready')).toBeVisible();
  await tap('heart crust');await tap('Toss dough');await tap('Roll dough');await tap('Roll dough');
  await tap('Spread tomato sauce');await tap('Cheeses');await tap('Sprinkle mozzarella');
  await tap('Toppings');await tap('Add pepperoni');await tap('Add pepperoni');
  await page.reload();await expect(page.locator('.pz-ticket')).toContainText('✓');
  await page.screenshot({path:'test-results/pizza.jpg',quality:90});
  await tap('Bake pizza');await tap('Take out pizza');await tap('Cut the pizza');await tap('Serve a slice');
  await expect(page.getByTestId('pizza-coins')).toContainText('5');
  await page.reload();await tap('Serve a slice');await tap('Serve a slice');await tap('Serve a slice');
  await expect(page.getByTestId('pizza-coins')).toContainText('5');await tap('Next customer');
  await expect(page.getByRole('button',{name:'Roll dough'})).toBeVisible();
});
test('finger roll and board strokes work without a recipe wizard',async({page})=>{
  await page.goto('/#/pizza');const board=page.locator('.pz-board');
  await board.tap();await board.tap();await board.tap();
  await expect(page.getByRole('button',{name:'Toppings'})).toBeVisible();
  const r=await board.boundingBox();await page.mouse.move(r.x+r.width*.3,r.y+r.height*.4);await page.mouse.down();
  await page.mouse.move(r.x+r.width*.65,r.y+r.height*.55,{steps:12});await page.mouse.up();
  await expect(page.locator('.pz-food circle')).not.toHaveCount(0);
  await page.reload();await expect(page.locator('.pz-food circle')).not.toHaveCount(0);
});
