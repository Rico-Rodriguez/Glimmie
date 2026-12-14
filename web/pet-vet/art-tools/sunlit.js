import {mkdir,readFile,writeFile,readdir,copyFile} from 'node:fs/promises';
import sharp from 'sharp';

// These are native manifest drawings. Leave the fill slots open so individual
// props in the same scene can use different native palettes.
export default async function build(id,source,icon){
  const games='../../App/Resources/Games/',dir=games+'Storybook/',out='public/room/'+id+'/';
  const manifest=JSON.parse(await readFile(dir+'storybook-'+source.toLowerCase()+'.json','utf8'));
  await mkdir(out,{recursive:true});
  for(const f of await readdir(games+source))if(f.endsWith('.wav'))await copyFile(games+source+'/'+f,out+f);
  const plates={...manifest.plates};
  for(const [key,v] of Object.entries({...manifest.scenes,...manifest.rooms})){
    plates[key]=v.file;if(v.front)plates[key+'-front']=v.front;
  }
  for(const [name,file] of Object.entries(plates))
    await sharp(dir+file.replace(/(?:\.png)?$/,'.png')).webp({quality:96}).toFile(out+name+'.webp');
  const figures=[];
  for(const [name,a] of Object.entries(manifest.items)){
    const box=a.artRect||a.ink||[0,0,...a.art];
    const paths=a.parts.map(p=>{
      const color=p.fill||'none';
      return '<path d="'+p.d+'" fill="'+(p.tintRole?'var(--room-'+p.tintRole+','+color+')':color)+'"'+(p.stroke?' stroke="'+p.stroke+'" stroke-width="'+(p.strokeWidth||2)+'"':'')+'/>';
    }).join('');
    figures.push('<symbol id="'+name.replaceAll('/','-')+'" preserveAspectRatio="none" viewBox="'+box.join(' ')+'">'+paths+'</symbol>');
    if(name===icon){
      const exact=paths.replace(/var\(--room-[^,]+,([^)]+)\)/g,'$1');
      await sharp(Buffer.from('<svg xmlns="http://www.w3.org/2000/svg" width="340" height="320" viewBox="'+box.join(' ')+'">'+exact+'</svg>')).webp().toFile(out+'icon.webp');
    }
  }
  if(!(icon in manifest.items))throw Error('Unknown '+id+' icon '+icon);
  await writeFile(out+'art.svg','<svg xmlns="http://www.w3.org/2000/svg">'+figures.join('\n')+'</svg>');
  const sizes=Object.fromEntries(Object.entries(manifest.items).map(([name,v])=>{
    // Fit standalone characters to their ink, not the native placement rectangle.
    const figure=(id==='garden'&&name.startsWith('visitor_'))||(id==='ice-cream'&&name.startsWith('cust_'));
    return [name,figure?(v.artRect||v.ink||v.art).slice(-2):v.size||v.repo||v.art];
  }));
  const rooms=Object.fromEntries(Object.entries(manifest.rooms||{}).map(([k,v])=>[k,v.surfaces]));
  const fronts=Object.keys(plates).filter(k=>k.endsWith('-front'));
  const {tints,geometry,tintSets,coverage,finds}=manifest;
  await writeFile(out+'info.json',JSON.stringify({sizes,rooms,fronts,tints,geometry,tintSets,coverage,finds}));
}
