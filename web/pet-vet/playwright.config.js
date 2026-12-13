import { defineConfig } from '@playwright/test';
import { existsSync } from 'node:fs';

const baseURL='http://127.0.0.1:5173';
const localChrome=process.platform==='win32' && existsSync('C:/Program Files/Google/Chrome/Application/chrome.exe');
export default defineConfig({
  testDir:'tests', testMatch:/real.*\.spec\.js$/, workers:1, timeout:30000,
  use:{baseURL,launchOptions:{executablePath:localChrome?'C:/Program Files/Google/Chrome/Application/chrome.exe':undefined,args:['--enable-unsafe-swiftshader']}},
  webServer:{command:'npm run preview',url:baseURL,reuseExistingServer:false}
});
