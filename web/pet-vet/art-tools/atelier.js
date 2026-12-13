import fs from 'node:fs';
import sharp from 'sharp';

export async function kit(id,room,plates,icon,frame,extra=[]){
 const base='../../App/Resources/Games/', out='public/room/'+id+'/', src=base+'Storybook/';
 fs.mkdirSync(out,{recursive:true});
 for(const key of [room.toLowerCase(),...extra]){
   const data=JSON.parse(fs.readFileSync(src+'storybook-'+key+'.json','utf8'));
   fs.writeFileSync(out+key+'.json',JSON.stringify(data));
 }
 for(const file of plates)await sharp(src+file+'.png').resize(1280).webp({quality:91}).toFile(out+file+'.webp');
 for(const folder of ['../../App/Resources/Sounds/',base+room+'/']){
   if(fs.existsSync(folder))for(const file of fs.readdirSync(folder).filter(x=>x.endsWith('.wav')))fs.copyFileSync(folder+file,out+file);
 }
 await sharp(Buffer.from('<svg xmlns="http://www.w3.org/2000/svg" width="460" height="460" viewBox="'+frame+'">'+icon+'</svg>')).webp({quality:94}).toFile(out+'icon.webp');
}
