import { test, expect } from '@playwright/test';

test.use({ hasTouch: true, viewport: { width: 390, height: 844 } });

test('swab persists; bandage pays five exactly once across reloads', async ({ page }) => {
  const swab = page.getByRole('button', { name: 'Swab', exact: true });
  const bandage = page.getByRole('button', { name: 'Bandage', exact: true });
  const coins = page.getByTestId('coins');
  const celebration = page.getByTestId('celebration');
  await page.goto('/');
  await expect(coins).toHaveText('0');
  await expect(swab).toBeEnabled();
  await page.screenshot({path:'test-results/Phone.png'});
  await swab.tap();
  await expect(bandage).toBeEnabled();
  await expect(coins).toHaveText('0');
  await page.reload();
  await expect(coins).toHaveText('0');
  await expect(bandage).toBeEnabled();
  const hit = await bandage.boundingBox();
  await bandage.tap();
  await page.touchscreen.tap(hit.x + hit.width/2, hit.y + hit.height/2);
  await expect(coins).toHaveText('5');
  await expect(celebration).toBeVisible();
  for (let i = 0; i < 2; i++) {
    await page.reload();
    await expect(coins).toHaveText('5');
    await expect(celebration).not.toBeVisible();
    await expect(swab).toBeDisabled();
    await expect(bandage).toBeDisabled();
    await page.touchscreen.tap(hit.x + hit.width/2, hit.y + hit.height/2);
    await expect(coins).toHaveText('5');
    await expect(celebration).not.toBeVisible();
  }
});

test('out-of-order touch cannot skip cleaning or earn coins', async ({ page }) => {
  await page.goto('/');
  const coins = page.getByTestId('coins');
  const bandage = page.getByRole('button', { name: 'Bandage', exact: true });
  const swab = page.getByRole('button', { name:'Swab' });
  await expect(swab).toBeEnabled();
  await expect(coins).toHaveText('0');
  const b = await bandage.boundingBox();
  await page.touchscreen.tap(b.x + b.width / 2, b.y + b.height / 2);
  await expect(coins).toHaveText('0');
  await expect(page.getByTestId('celebration')).not.toBeVisible();
  await swab.tap();
  await expect(coins).toHaveText('0');
  await bandage.tap();
  await expect(coins).toHaveText('5');
});

test('tablet scene, keyboard and offline reload', async ({page,context})=>{
  await page.setViewportSize({width:1180,height:820});
  page.on('pageerror',e=>console.error(e.message));
  page.on('console',e=>{if(e.type()==='error') console.error(e.text());});
  await page.goto('/');
  const first=page.getByRole('button',{name:'Swab'});
  await expect(first).toBeEnabled();
  await page.screenshot({path:'test-results/Pet-Vet.png'});
  await page.evaluate(()=>navigator.serviceWorker.ready.then(()=>true));
  await first.press('Enter');
  const next=page.getByRole('button',{name:'Bandage'});
  await expect(next).toBeEnabled();
  await page.reload();
  await expect(next).toBeEnabled();
  await context.setOffline(true);
  await page.reload();
  await expect(next).toBeEnabled();
  await next.press('Space');
  await expect(page.getByTestId('coins')).toHaveText('5');
  await page.waitForTimeout(950); // Capture the floating hearts, not just their first frame.
  await page.screenshot({path:'test-results/Healed.png'});
});

test('two tabs share the same receipt',async({page,context})=>{
  await page.goto('/');
  await page.getByRole('button',{name:'Swab'}).click();
  const next=page.getByRole('button',{name:'Bandage'});
  await expect(next).toBeEnabled();
  const second=await context.newPage();
  await second.goto('/');
  const other=second.getByRole('button',{name:'Bandage'});
  await expect(other).toBeEnabled();
  await Promise.all([next,other].map(x=>x.evaluate(btn=>btn.click())));
  for(const p of [page,second]) {
    await expect(p.getByTestId('coins')).toHaveText('5');
    await p.reload();
    await expect(p.getByTestId('coins')).toHaveText('5');
  }
});

test('dragging outside does nothing; a drop on the paw works',async({page})=>{
  await page.goto('/');
  const swab=page.getByRole('button',{name:'Swab'});
  const paw=page.locator('#paw');
  await expect(swab).toBeEnabled();
  await swab.dragTo(page.locator('#home'));
  await expect(swab).toBeEnabled();
  await swab.dragTo(paw);
  await expect(page.getByRole('button',{name:'Bandage'})).toBeEnabled();
  await paw.tap();
  await expect(page.getByTestId('coins')).toHaveText('5');
});

test('an aborted payout cannot celebrate or lose the cleaned checkpoint',async({page})=>{
  await page.goto('/');
  await page.getByRole('button',{name:'Swab'}).tap();
  const bandage=page.getByRole('button',{name:'Bandage'});
  await expect(bandage).toBeEnabled();
  await page.evaluate(()=>{
    const put=IDBObjectStore.prototype.put;
    IDBObjectStore.prototype.put=function(value,key){
      const request=put.call(this,value,key);
      if(key==='current' && value.step===2) this.transaction.abort();
      return request;
    };
  });
  await bandage.tap();
  await expect(page.getByRole('dialog')).toBeVisible();
  await expect(page.getByTestId('coins')).toHaveText('0');
  await expect(page.getByTestId('celebration')).toBeHidden();
  await page.reload();
  await expect(bandage).toBeEnabled();
  await bandage.tap();
  await expect(page.getByTestId('coins')).toHaveText('5');
});
