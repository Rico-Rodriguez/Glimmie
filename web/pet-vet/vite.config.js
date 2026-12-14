import {defineConfig} from 'vite';
import {createHash} from 'node:crypto';
import {readFile,writeFile,readdir,mkdir,copyFile,cp} from 'node:fs/promises';
import {existsSync} from 'node:fs';
import {relative,join} from 'node:path';
import buildVet from './art-tools/vet-real.js';

async function prepareArt(){
  const native='../../App/Resources/';
  for(const [room,source] of [['bakery','Bakery'],['pet-vet','PetVet']]){
    const dir='public/room/'+room+'/';
    await mkdir(dir,{recursive:true});
    const audio=native+'Games/'+source+'/';
    for(const f of await readdir(audio))if(f.endsWith('.wav'))await copyFile(audio+f,dir+f);
  }
  for(const name of ['Fredoka-SemiBold.ttf','OFL-Fredoka.txt'])await copyFile(native+'Fonts/'+name,'public/room/'+name);
  await copyFile('art-tools/endpaper.svg','public/room/endpaper.svg');
  await buildVet();
  if(existsSync('art-tools/bakery-real.js')) {
    const file=new URL('./art-tools/bakery-real.js',import.meta.url);
    await (await import(file.href)).default();
  }
  for(const e of await readdir('src/real',{withFileTypes:true})){
    if(!e.isDirectory()||!existsSync('src/real/'+e.name+'/index.ts'))continue;
    const file='./art-tools/'+e.name+'.js';
    if(existsSync(file))await (await import(new URL(file,import.meta.url).href)).default();
  }
}

// Production preview serves dist as built, including its hashed offline assets.
export default defineConfig(async ({isPreview})=>{
  if(!isPreview)await prepareArt();
  return {
    build:{target:'es2022',copyPublicDir:false},
    plugins:[{
      name:'real-slice-offline',apply:'build',
      async closeBundle() {
        // Deliberately do not release old game-art/ or proof-of-concept bundles.
        await cp('public/room','dist/room',{recursive:true});
        await copyFile('public/manifest.webmanifest','dist/manifest.webmanifest');
        const list=(await readdir('dist',{recursive:true,withFileTypes:true}))
          .filter(e=>e.isFile()&&e.name!=='sw.js')
          .map(e=>relative('dist',join(e.parentPath,e.name)).replaceAll('\\','/')).sort();
        const worker=await readFile('worker.js','utf8');
        const digest=createHash('sha256').update(JSON.stringify(list)).update(worker);
        for(const file of list)digest.update(await readFile('dist/'+file));
        await writeFile('dist/sw.js','const cacheName="glimmie-real-'+digest.digest('hex').slice(0,16)+'";\nconst files='+JSON.stringify(list)+';\n'+worker);
      }
    }]
  };
});
