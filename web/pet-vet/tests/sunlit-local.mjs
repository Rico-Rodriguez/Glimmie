// Standalone lane runner for local component regression, not the shared save adapter.
import {createServer} from 'vite';
import {chromium} from '@playwright/test';
import config from '../playwright.config.js';
import assert from 'node:assert/strict';
const id=process.argv[2];
await (await import('../art-tools/'+id+'.js')).default();
const server=await createServer({configFile:false,server:{host:'127.0.0.1',port:5386,strictPort:true}});
await server.listen();
const browser=await chromium.launch({...config.use.launchOptions});
try{
 const page=await browser.newPage({viewport:{width:1050,height:788},reducedMotion:'reduce'});
 page.on('pageerror',e=>console.error(e));
 await page.route('**/test',r=>r.fulfill({contentType:'text/html',body:'<!doctype html><body style="margin:0"><main id="test"></main></body>'}));
 await page.goto('http://127.0.0.1:5386/test');
 await page.evaluate(async id=>{
   const {mount,valid}=await import('/src/real/'+id+'/index.ts');
   const awards=new Set();
   const api={read:()=>window.snapshot||null,owns:()=>false,onChange:()=>()=>{},home(){},muted:()=>false,toggleMute(){},sound(){},coins:()=>window.coins||0,
    save:async (data,a)=>{if(!valid(data))return false;if(a){if(awards.has(a.id))throw Error('duplicate receipt');awards.add(a.id);window.coins=api.coins()+a.amount;}
      window.snapshot=structuredClone(data);return true;}};
   let stop;window.remount=async()=>{stop?.();stop=await mount(document.getElementById('test'),api);};await window.remount();
 },id);
 const step=async k=>{if(k==='reload')return page.evaluate(()=>window.remount());
   if(k.startsWith('snap')){await page.waitForTimeout(450);console.log(await page.locator(".sn-stage").evaluate(e=>[e.getBoundingClientRect().toJSON(),e.querySelector("img").naturalWidth]));return page.screenshot({path:'test-results/'+id+k+'.jpg'});}
   await page.locator(k==='first'?'[data-do^="pick:"]':'[data-do="'+k+'"]').first().click({timeout:3500});
   assert.equal(await page.locator('.sn-warn').count(),0,'invalid state at '+k);};
 const {path}=await import('./'+id+'-path.js');
 for(const k of path)await step(k);
 const result=await page.evaluate(()=>[window.coins,window.snapshot?.finds]);console.log(id,'PASS',result);assert.ok(result[0]>0);
}finally{await browser.close();await server.close();}
