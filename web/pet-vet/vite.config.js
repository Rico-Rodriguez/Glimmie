import { defineConfig } from 'vite';
import { createHash } from 'node:crypto';
import { readFile, writeFile, readdir, mkdir } from 'node:fs/promises';
import { relative,join } from 'node:path';
import sharp from 'sharp';

// Derive only this patient's art from the same vector parts as PetVetFlat.swift.
const source = '../../App/Resources/Games/Storybook/';
const { items, anchors } = JSON.parse(await readFile(source + 'storybook-petvet.json'));
const dir = 'public/room/';
await mkdir(dir, { recursive: true });
const paths = id => items[id].parts.map(p =>
  '<path d="'+p.d+'" fill="'+(p.fill || 'none')+'" fill-rule="evenodd" stroke="'+(p.stroke || 'none')+
  '" stroke-width="'+(p.strokeWidth || 0)+'" stroke-linecap="round" stroke-linejoin="round" opacity="'+(p.opacity ?? 1)+'"/>'
).join('');
function layer(id, x=0, y=0, frame=items[id].repo) {
  const [a,b,w,h] = frame, [u,v] = items[id].art;
  return '<g transform="translate('+(x+a)+' '+(y+b)+') scale('+w/u+' '+h/v+')">'+paths(id)+'</g>';
}
const svg = (w,h,inner) => Buffer.from('<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+'" viewBox="0 0 '+w+' '+h+'">'+inner+'</svg>');
const png = (name,w,h,inner,scale=2) => sharp(svg(w,h,inner),{density:72*scale}).png({palette:true,quality:96}).toFile(dir+name+'.png');
const bunny = items['patient:bunny'];
// Soften the adult-looking brow angle at phone scale. Keep all of the original ink.
for (const part of items['code:eyes_sad'].parts.filter(p=>p.stroke)) {
  part.d=part.d.replaceAll(',26.0',',TEMP').replaceAll(',40.0',',26.0').replaceAll(',TEMP',',40.0');
}
// Give the features a little more clearance from the ears for this one-patient crop.
const base = layer('patient:bunny') +
  '<ellipse cx="300" cy="310" rx="42" ry="24" fill="#F4EBD9"/>' +
  bunny.face.eyes.map(([x,y,w,h])=>'<ellipse cx="'+(x+w/2)+'" cy="'+(y+h/2)+'" rx="26" ry="32" fill="'+bunny.face.cover+'"/>').join('') +
  '<ellipse cx="300" cy="321" rx="46" ry="12" fill="'+bunny.face.mouthCover+'"/>' +
  '<rect x="285" y="338" width="30" height="15" rx="7" fill="#b96d67"/><g fill="#f09a8f" opacity=".55"><ellipse cx="195" cy="356" rx="23" ry="13"/><ellipse cx="405" cy="356" rx="23" ry="13"/></g>';
await png('bunny',600,660,base);
for (const eye of ['sad','open','blink','happy']) await png(eye,248,120,paths('code:eyes_'+eye));
for (const mouth of ['frown','smile','grin']) await png(mouth,160,100,paths('code:mouth_'+mouth));
for (const prop of ['scrape','scrapeClean','bandage']) {
  const id='prop:'+prop;
  await png(prop,140,140,layer(id,70,70,prop==='bandage' ? [-49,-49,98,98] : items[id].repo));
}
for (const tool of ['swab','bandage']) {
  const id='tool:'+tool;
  await png('tool-'+tool,...items[id].art,paths(id),1);
}
await png('heart',200,200,paths('code:heart'),1);
await png('icon',512,512,'<rect width="512" height="512" rx="100" fill="#55b8aa"/><g transform="translate(-53 -116) scale(1.03)">'+base+layer('code:eyes_happy',176,248)+layer('code:mouth_smile',300,364)+'</g>',1);
const backgrounds = {
  home:'bg_rainbow', 'dress-up':'bg_bedroom', fairies:'fairies-berry', salon:'storybook-salon-berry',
  spa:'spa-sky', 'pet-vet':'petvet-exam', bakery:'bakery-backdrop', tidy:'tidy-room-bedroom',
  garden:'garden-backyard', aquarium:'aquarium-reef-tank', 'ice-cream':'icecream-parlor-sky',
  pizza:'pizza-pizzeria-wall', 'potion-lab':'bg_night','sticker-book':'bg_dots','treasure-shop':'bg_castle'
};
for(const [name,file] of Object.entries(backgrounds)){
  await sharp(source+file+'.png').resize({width:1450,withoutEnlargement:true})
    .webp({quality:85}).toFile(dir+name+'.webp');
}
await sharp(dir+'icon.png').resize(192).toFile(dir+'icon-192.png');
await writeFile(dir+'anchors.json', JSON.stringify({paw:anchors.pawL,eye:[bunny.eye[0],bunny.eye[1]+38],mouth:[bunny.mouth[0],bunny.mouth[1]+38]}));

// Build an offline set only for this local app. A failed install leaves the old worker active.
export default defineConfig({
  build: { target:'es2022' },
  plugins: [{
    name:'pet-vet-cache',apply:'build',
    async closeBundle() {
      const list=(await readdir('dist',{recursive:true,withFileTypes:true}))
        .filter(e=>e.isFile() && e.name!=='sw.js')
        .map(e=>relative('dist',join(e.parentPath,e.name)).replaceAll('\\','/')).sort();
      const digest=createHash('sha256').update(JSON.stringify(list));
      for(const file of list) digest.update(await readFile('dist/'+file));
      await writeFile('dist/sw.js', 'const cacheName="pet-vet-'+digest.digest('hex').slice(0,16)+'";\nconst files='+JSON.stringify(list)+';\n'+await readFile('worker.js','utf8'));
    }
  }]
});
