import sharp from 'sharp';
import {readFile,readdir,copyFile,mkdir,writeFile} from 'node:fs/promises';

// Sprite geometry and tints come directly from the native Storybook kit.
export default async function spa(){
 const base='../../App/Resources/Games/', folder=base+'Storybook/', out='public/room/spa/';
 await mkdir(out,{recursive:true});
 const read=async id=>JSON.parse(await readFile(folder+'storybook-'+id+'.json','utf8'));
 const kit=await read('spa'), dress=await read('dressup');
 if(kit.schema!=='glimmie.storybook-spa.v1'||Object.keys(kit.items).length!==53)throw Error('Unexpected Spa art manifest');
 const paths=(parts,tint)=>parts.map(p=>'<path d="'+p.d+'" fill="'+((tint&&p.tintRole&&p.fill)?tint:(p.fill||'none'))+'" stroke="'+(p.stroke||'none')+'" stroke-width="'+(p.strokeWidth??0)+'" fill-rule="evenodd" stroke-linejoin="round" stroke-linecap="round" opacity="'+(p.opacity??1)+'"/>').join('');
 const box=(rect,body)=>'<svg xmlns="http://www.w3.org/2000/svg" viewBox="'+rect.join(' ')+'" width="'+Math.ceil(rect[2]*2)+'" height="'+Math.ceil(rect[3]*2)+'">'+body+'</svg>';
 const entries=[];
 const emit=async (id,rect,body)=>{
   const svg=box(rect,body);entries.push(id);
   await sharp(Buffer.from(svg)).webp({quality:94,alphaQuality:100}).toFile(out+id+'.webp');
 };
 for(const [id,v] of Object.entries(kit.items)){
   await emit(id,v.artRect,paths(v.parts.map(p=>p.feature==='mouth'&&p.fill==='#F2A45A'?{...p,fill:'#a25548'}:p)));
   if(['tool-sponge','foam-cluster','tool-sheepTowel'].includes(id)){
     for(const [i,color] of kit.tints.foam.entries())await emit(id+'-'+i,v.artRect,paths(v.parts,color));
   }
 }
 const d=id=>paths(dress.items[id].parts.filter(p=>p.role!=='hairSplitFront'));
 const drawBody=paths(dress.body.filter(p=>['neck','arm','hand','under'].includes(p.role)));
 // Register the dressup 1024-art rig to Spa's 600x900 figure using the eye anchors.
 const hair='<g transform="translate(300 326) scale(.82) translate(-512 -408)">';
 const bust=hair+d('hb_buns')+drawBody+d('face_round')+d('br_soft')+d('b_rosy')+d('n_button')+'</g>';
 const fringe=hair+d('hf_swept')+'</g>';
 await emit('bust',[0,0,600,533],bust);
 await emit('fringe',[0,0,600,533],fringe);
 await emit('icon',[48,45,504,504],bust+fringe+paths(kit.items['girl-spa-giggle'].parts)+'<g transform="translate(180 40) scale(.85)">'+paths(kit.items['foam-cluster'].parts)+'</g>');
 await sharp(folder+'spa-sky.png').webp({quality:93}).toFile(out+'sky.webp');
 entries.push('sky');
 for(const name of await readdir(base+'Spa'))if(name.endsWith('.wav'))await copyFile(base+'Spa/'+name,out+name);
 await writeFile(out+'kit.json',JSON.stringify({entries,geometry:kit.geometry,tints:kit.tints,dock:kit.dock}));
}
