import build from './sunlit.js';
import {readFile,writeFile} from 'node:fs/promises';
export default async function generate(){
  await build('aquarium','Aquarium','fish/goldfish');
  const {items}=JSON.parse(await readFile('../../App/Resources/Games/Storybook/storybook-aquarium.json','utf8'));
  await writeFile('public/room/aquarium/faces.json',JSON.stringify(Object.fromEntries(Object.entries(items).filter(([,v])=>v.eyes).map(([k,{ink,eyes}])=>[k,{ink,eyes}]))));
}
