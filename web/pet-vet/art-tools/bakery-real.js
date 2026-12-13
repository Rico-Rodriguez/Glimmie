import {readFile, writeFile, mkdir} from 'node:fs/promises';
import sharp from 'sharp';

// A symbol per manifest entry; no generic web substitutes for kitchen art.
// Symbols stay local to this build and use SVG fills, not CSS blend filters.
export default async function bakeryArt() {
  const root = '../../App/Resources/Games/';
  const src = root+'Storybook/';
  const out = 'public/room/bakery-real/';
  await mkdir(out,{recursive:true});
  const b = JSON.parse(await readFile(src+'storybook-bakery.json','utf8'));
  if (b.schema !== 'glimmie.storybook-bakery.v1') throw Error('Unexpected Bakery art');
  const symbols = Object.entries(b.items).map(([key,item]) => {
    const fit = item.fit === 'fill' ? 'none' : item.fit === 'containBottom' ? 'xMidYMax meet' : 'xMidYMid meet';
    const paths = item.parts.map(p => {
      const fill = p.tintRole ? 'var(--bk-'+p.tintRole+', '+p.fill+')' : p.fill || 'none';
      return '<path d="'+p.d+'" fill="'+fill+'"'+(p.stroke?' stroke="'+p.stroke+'" stroke-width="'+(p.strokeWidth??6)+'"':'')+'/>';
    });
    return '<symbol id="'+key+'" viewBox="'+item.artRect.join(' ')+'" preserveAspectRatio="'+fit+'">'+paths.join('')+'</symbol>';
  });
  await writeFile(out+'art.svg','<svg xmlns="http://www.w3.org/2000/svg" stroke-linecap="round" stroke-linejoin="round">'+symbols.join('\n')+'</svg>');
  for (const [id,plate] of Object.entries(b.plates))
    await sharp(src+plate.file).webp({quality:95,alphaQuality:100}).toFile(out+id+'.webp');
  // Keep the face and fur on separate planes to swap expressions without jumps.
  const atlas = JSON.parse(await readFile(root+'Bakery/sprites/atlas.json','utf8'));
  for (const {id} of atlas.sprites) {
    await Promise.all(['base','face_idle','face_chew','face_star','face_happy_open','face_blink'].map(name =>
      sharp(root+'Bakery/sprites/layers/'+id+'/'+name+'.png').resize(690,690).webp({quality:92,alphaQuality:100})
        .toFile(out+id+'-'+name+'.webp')));
  }
}
