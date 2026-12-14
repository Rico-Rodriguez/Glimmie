// Assemble full-size browser captures into one comparison per scene and a room index.
import sharp from 'sharp';
import {mkdir,readdir,writeFile,access} from 'node:fs/promises';
const root='playtest/'+(process.argv[2]||'final');
await mkdir(root+'/sheets',{recursive:true});
const tile=async (width,name,left,top,w)=>({
  input:await sharp(root+'/'+width+'/'+name+'.jpg').resize(w).png().toBuffer(),left,top
});
const label=(name,left,top)=>({left,top,input:Buffer.from(
  '<svg width="370" height="34"><text x="8" y="24" font-family="Arial" font-size="20" font-weight="bold" fill="#663b36">'+name+'</text></svg>'
)});
async function sheet(name,width,height,tiles){
  await sharp({create:{width,height,channels:3,background:'#fff5e1'}})
    .composite(tiles).jpeg({quality:93}).toFile(root+'/'+name+'.jpg');
}
const cards=[];
const viewports=[[1024,768],[1366,768],[844,390],[390,844]];
for(const file of await readdir(root+'/1024')){
  if(!/^[a-z0-9-]+\.jpg$/.test(file))continue;
  const name=file.slice(0,-4);
  const links=viewports.map(([w,h])=>'<a href="'+w+'/'+file+'">'+w+' × '+h+'</a>').join(' ');
  const before=await access('playtest/before/1024/'+file).then(()=>true,()=>false);
  cards.push('<section id="'+name+'"><h2>'+name.replaceAll('-',' ')+'</h2>'+
    '<a href="sheets/'+file+'"><img loading="lazy" src="sheets/'+file+'" alt="'+name+' at four screen sizes"></a>'+
    '<nav>Full size '+links+'</nav>'+
    (before&&!root.endsWith('/before')?'<nav>Before '+links.replaceAll('href="','href="../before/')+'</nav>':'')+'</section>');
  await sheet('sheets/'+name,1232,504,[
    await tile(1024,name,0,0,492),await tile(1366,name,502,0,484),
    await tile(844,name,502,280,484),await tile(390,name,996,0,233),
    label(name,12,382),label('1024 × 768     /     1366 × 768',12,422),
    label('844 × 390       /     390 × 844',12,460)
  ]);
}
const thumbs=[];
for(const [i,name] of ['home-1','kitty','cupcake','dress-up','fairies','salon','spa','tidy','garden',
  'aquarium','ice-cream','pizza','potion-lab','sticker-book','treasure-shop'].entries()){
  const x=i%3*368,y=Math.floor(i/3)*310;
  thumbs.push(await tile(1024,name,x,y,360),label(({kitty:'pet-vet',cupcake:'bakery'})[name]||name,x,y+270));
}
await sheet('contact',1096,1550,thumbs);
await writeFile(root+'/index.html',`<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Glimmie · Browser playtest</title><style>
body{margin:auto;padding:2vw;max-width:1260px;background:#fcf0da;color:#5e3934;font:17px/1.5 system-ui}
section{background:#fffaf2;border-radius:22px;margin:2em 0;padding:1em}
h2{margin:0 0 .6em;text-transform:capitalize}img{width:100%;border-radius:12px}
nav{display:flex;gap:1em;flex-wrap:wrap;margin:.6em 0}a{color:#21635b;font-weight:600}
</style><h1>Glimmie · Browser playtest</h1><a href="contact.jpg">All 14 rooms</a>
${cards.join('\n')}</html>`);
