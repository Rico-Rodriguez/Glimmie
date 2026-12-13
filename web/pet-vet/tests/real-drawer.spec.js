import {test,expect} from '@playwright/test';

test.use({viewport:{width:1024,height:768},hasTouch:true});
test('Home | browse the full registry in groups of four without invalidating a save',async({page})=>{
  await page.goto('/');
  const cards=page.locator('.real-pair button');
  await expect(cards.first()).toBeVisible();
  const pages=await page.locator('.real-pages i').count(),ids=new Set();
  for(let i=0;i<pages;i++){
    const found=await cards.evaluateAll(async list=>Promise.all(list.map(async b=>{
      const img=b.querySelector('img');
      await img.decode();
      const r=b.getBoundingClientRect();
      if(!img.naturalWidth||r.right>window.innerWidth||r.bottom>window.innerHeight||r.width<44)throw Error('Unusable card '+b.dataset.testid);
      return b.dataset.testid;
    })));
    expect(found.length).toBeGreaterThan(0);expect(found.length).toBeLessThanOrEqual(4);
    for(const key of found){expect(ids.has(key)).toBe(false);ids.add(key);}
    if(!i){
      await page.evaluate(()=>document.fonts.ready);
      await page.screenshot({path:(process.env.GLIMMIE_PROOF?'proof/real':'test-results')+'/home.jpg',quality:93});
    }
    if(pages>1)await page.getByTestId('next-page').tap();
  }
  await expect(cards.first()).toHaveAttribute('data-testid','game-pet-vet');
  expect(ids.has('game-coloring')).toBe(false);
  await expect(page.locator('.purse')).toHaveText('0');
});
