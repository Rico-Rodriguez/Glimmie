import {mkdir,copyFile,readFile,writeFile,readdir} from 'node:fs/promises';
import sharp from 'sharp';

export default async function generate(){
  const dir='public/room/pizza/', games='../../App/Resources/Games/', src=games+'Storybook/';
  await mkdir(dir,{recursive:true});
  const sheet=JSON.parse(await readFile(src+'storybook-pizza.json','utf8'));
  const symbols=[];
  for(const [id,item] of Object.entries(sheet.items)){
    const body=item.parts.map(p=>{
      const color=p.fill||'none', stroke=p.stroke||'none';
      const fill=p.tintRole&&p.fill?'var(--'+p.tintRole+','+color+')':color;
      return '<path d="'+p.d+'" fill="'+fill+'" stroke="'+stroke+'" stroke-width="'+(p.strokeWidth??1)+'" opacity="'+(p.opacity??1)+'"/>';
    }).join('');
    symbols.push('<symbol id="pz-'+id.replaceAll('/','-')+'" viewBox="'+item.artRect.join(' ')+'">'+body+'</symbol>');
  }
  await writeFile(dir+'symbols.svg','<svg xmlns="http://www.w3.org/2000/svg" width="0" height="0" style="position:absolute" stroke-linejoin="round" stroke-linecap="round">'+symbols.join('')+'</svg>');
  const audio=games+'Pizza/';
  for(const file of await readdir(audio))if(file.endsWith('.wav'))await copyFile(audio+file,dir+file);

  if(sheet.schema!=='glimmie.storybook-pizza.v1')throw Error('Changed pizza atlas');
  await writeFile(dir+'crust.json',JSON.stringify(Object.fromEntries(sheet.coverage.crusts.map(id=>[id,sheet.items[id].parts[0].d]))));
  await sharp(src+'pizza-pizzeria-wall.png').webp({quality:93}).toFile(dir+'wall.webp');
  const badge=sheet.items.firstPizza.parts.map(p=>'<path d="'+p.d+'" fill="'+(p.fill||'none')+'" stroke="'+(p.stroke||'none')+'" stroke-width="'+(p.strokeWidth||1)+'"/>').join('');
  await sharp(Buffer.from('<svg xmlns="http://www.w3.org/2000/svg" width="384" height="384" viewBox="-90 -90 180 180" stroke-linecap="round">'+badge+'</svg>')).webp().toFile(dir+'icon.webp');
}
