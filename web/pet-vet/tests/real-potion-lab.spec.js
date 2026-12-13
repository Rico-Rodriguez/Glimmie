import {test,expect} from '@playwright/test';
import {match,fresh,needs} from '../src/real/potion-lab/model';
test.use({viewport:{width:1024,height:768},hasTouch:true});
test('all ten recipe matches and heat and moon constraints',()=>{
  needs.forEach((brews,i)=>expect(match({...fresh(),brews,heat:i===5,night:i===3})).toBe(i));
  expect(match({...fresh(),brews:needs[5]})).toBe(10);
  expect(match({...fresh(),brews:needs[3]})).toBe(10);
});
test('discover, reload the bench and feed a wish exactly once',async({page})=>{
  await page.goto('/#/potion-lab');await expect(page.getByTestId('potion-lab-ready')).toBeVisible();
  const tap=name=>page.getByRole('button',{name,exact:true}).tap();
  await tap('Fairy rose');await tap('Star glitter');
  await expect(page.getByTestId('potion-coins')).toContainText('4');
  await tap('Stir');await page.screenshot({path:'test-results/potion-lab.jpg',quality:90});
  await tap('Bottle potion');await expect(page.getByLabel('Give love potion')).toBeVisible();
  await page.reload();await tap('Give love potion');
  await expect(page.getByTestId('potion-coins')).toContainText('7');
  await page.reload();await expect(page.getByLabel('Give love potion')).toHaveCount(0);
  await tap('Fairy rose');await tap('Star glitter');await tap('Change friend');
  await expect(page.getByTestId('potion-coins')).toContainText('7');
  await expect(page.getByLabel('Play with dragon')).toBeVisible();
});
