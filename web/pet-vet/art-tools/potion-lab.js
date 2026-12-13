import {mkdir,copyFile,readFile,writeFile,readdir} from 'node:fs/promises';
import sharp from 'sharp';

export default async function generate(){
  const dir='public/room/potion-lab/', games='../../App/Resources/Games/', src=games+'Storybook/';
  await mkdir(dir,{recursive:true});
  const sheet=JSON.parse(await readFile(src+'storybook-potionlab.json','utf8'));
  const symbols=[];
  for(const [id,item] of Object.entries(sheet.items)){
    const body=item.parts.map(p=>{
      const color=p.fill||'none', stroke=p.stroke||'none';
      const fill=p.tintRole&&p.fill?'var(--'+p.tintRole+','+color+')':color;
      return '<path d="'+p.d+'" fill="'+fill+'" stroke="'+stroke+'" stroke-width="'+(p.strokeWidth??1)+'" opacity="'+(p.opacity??1)+'"/>';
    }).join('');
    if(id.startsWith('creatures/')){
      const [lx,rx,y,mx,my,eyes,mouth]=sheet.faces[id.split('/')[1]];
      const face=(key,x,y,k)=>'<g transform="translate('+x+' '+y+') scale('+k+') translate(-60 -60)">'+sheet.items['code/'+key].parts.map(p=>'<path d="'+p.d+'" fill="'+(p.fill||'none')+'" stroke="'+(p.stroke||'none')+'" stroke-width="'+(p.strokeWidth??1)+'"/>').join('')+'</g>';
      for(const exp of ['open','closed','sparkle','happy']){
        const sprite=body+face('eye_'+exp,lx,y,eyes)+face('eye_'+exp,rx,y,eyes)+face(exp==='happy'?'mouth_grin':'mouth_smile',mx,my,mouth);
        const svg='<svg xmlns="http://www.w3.org/2000/svg" width="460" height="510" viewBox="'+item.artRect.join(' ')+'" preserveAspectRatio="xMidYMax meet" stroke-linecap="round">'+sprite+'</svg>';
        await sharp(Buffer.from(svg)).webp({quality:94}).toFile(dir+id.split('/')[1]+'-'+exp+'.webp');
      }
    }
    symbols.push('<symbol id="pl-'+id.replaceAll('/','-')+'" viewBox="'+item.artRect.join(' ')+'">'+body+'</symbol>');
  }
  await writeFile(dir+'symbols.svg','<svg xmlns="http://www.w3.org/2000/svg" width="0" height="0" style="position:absolute" stroke-linejoin="round" stroke-linecap="round">'+symbols.join('')+'</svg>');
  const audio=games+'PotionLab/';
  for(const file of await readdir(audio))if(file.endsWith('.wav'))await copyFile(audio+file,dir+file);

  for(const [key,base] of Object.entries(sheet.plates))await sharp(src+base+'.png').webp({quality:93}).toFile(dir+key+'.webp');
  await copyFile(dir+'unicorn-open.webp',dir+'icon.webp');
}
