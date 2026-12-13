import {readFile,writeFile,mkdir,copyFile} from 'node:fs/promises';
import sharp from 'sharp';

const base='../../App/Resources/Games/Storybook/';
const target='public/room/pet-vet/';
function box([x,y,w,h],fill){
  return '<ellipse cx="'+(x+w/2)+'" cy="'+(y+h/2)+'" rx="'+w/2+'" ry="'+h/2+'" fill="'+fill+'"/>';
}
function path(p){
  return '<path fill="'+(p.fill??'none')+'" stroke="'+(p.stroke??'none')+'" opacity="'+(p.opacity??1)+
    '" stroke-width="'+(p.strokeWidth??0)+'" stroke-linejoin="round" stroke-linecap="round" d="'+p.d+'"/>';
}
function svg(viewBox,content){
  const [, ,w,h]=viewBox;
  return '<svg xmlns="http://www.w3.org/2000/svg" width="'+Math.round(w*2)+'" height="'+Math.round(h*2)+
    '" viewBox="'+viewBox.join(' ')+'" preserveAspectRatio="none">'+content+'</svg>';
}
// Native layers are placed from cropped artRect into repo coordinates. All facial
// masks use patient coordinates; the puppy's tan patch is redrawn inside the mask.
function layer(i,parts=i.parts){
  const [a,b,w,h]=i.repo,[x,y,u,v]=i.artRect;
  return '<g transform="translate('+a+' '+b+') scale('+w/u+' '+h/v+') translate('+(-x)+' '+(-y)+')">'+parts.map(path).join('')+'</g>';
}
function patient(name,i,items) {
  const {face,eye,mouth}=i;
  const scale=(600-2*eye[0])/124;
  let p=layer(i);
  function mask(rect,color,id,patch=false){
    p+=box(rect,color);
    if(name==='puppy'&&patch){
      p+='<defs><clipPath id="'+id+'">'+box(rect,'white')+'</clipPath></defs><g clip-path="url(#'+id+')">'+
        layer(i,[i.parts[1],i.parts[3]])+'</g>';
    }
  }
  face.eyes.forEach(([x,y,w,h],n)=>{
    const cx=n?600-eye[0]:eye[0],cy=eye[1];
    const left=Math.min(x,cx-19*scale),top=Math.min(y,cy-24*scale);
    const width=Math.max(x+w,cx+19*scale)-left,height=Math.max(y+h,cy+24*scale)-top;
    mask([left-.13*width,top-.13*height,width*1.26,height*1.26],n?face.rightCover:face.cover,'eye'+n,n===1);
  });
  mask(face.mouth,face.mouthCover,'mouth',true);
  if(face.underlayCover)mask(face.underlayCover,'#F4EBD9','under');
  for (const [n,x] of [196,404].entries()){
    p+='<g transform="translate('+x+' 322) scale(.71158) translate('+(n?-245:-55)+' -40)" opacity=".65">'+
      path(items['code:cheeks'].parts[n])+'</g>';
  }
  const ink=face.ink==='#FDF8EE';
  function portrait(eyes,smile){
    const eyesLayer='<g transform="translate(300 '+eye[1]+') scale('+scale+') translate(-124 -62)">'+
      layer(items['code:eyes_'+eyes])+'</g>';
    const mouthLayer='<g transform="translate('+mouth.join(' ')+')">'+layer(items['code:mouth_'+smile])+'</g>';
    return p+(ink?reverse(eyesLayer):eyesLayer)+mouthLayer;
  }
  return {p,sad:portrait('sad','frown'),happy:portrait('happy','smile')};
}
function reverse(s){return s.replaceAll('#2E4057','TEMP').replaceAll('#FDF8EE','#2E4057').replaceAll('TEMP','#FDF8EE');}
async function raster(name,s,small=false){
  let pipeline=sharp(Buffer.from(s));
  if(small)pipeline=pipeline.resize(300);
  return pipeline.webp({lossless:true}).toFile(target+name+'.webp');
}
export default async function buildVet(){
  await mkdir(target,{recursive:true});
  const {items,anchors,order,toolOrder}=JSON.parse(await readFile(base+'storybook-petvet.json','utf8'));
  const meta={items:{},anchors,order,toolOrder};
  // The source's descending inner brows read as anger at tablet scale.
  // Retain the traced eyes, reversing only the two brow slopes for a worried pose.
  for(const p of items['code:eyes_sad'].parts.filter(p=>p.stroke)){
    p.d=p.d.replaceAll(',26.0',',TEMP').replaceAll(',40.0',',26.0').replaceAll(',TEMP',',40.0');
  }
  for(const [key,i] of Object.entries(items)){
    const {parts,...metadata}=i;
    meta.items[key]=metadata;
    const [kind,name]=key.split(':');
    if(kind==='patient'){
      const poses=patient(name,i,items);
      for(const [pose,content] of Object.entries(poses)){
        await raster('patient-'+name+'-'+pose,svg([0,0,600,660],content),pose!=='p');
      }
    }else{
      const markup=svg(i.artRect,parts.map(path).join(''));
      await raster(kind+'-'+name,markup);
      if(key==='tool:stethoscope'||name==='bandage'){
        const [ax,ay,aw,ah]=i.artRect,[x,y,w,h]=i.repo;
        const [tx,ty]=i.tip??[0,0];
        const medallion='<circle r="19" fill="#FFDF7D" stroke="#D79B4D" stroke-width="2.8"/><path d="M0 11C-22 -3 -9 -17 0 -7C9 -17 22 -3 0 11Z" fill="#EC8F9F" stroke="#B44669" stroke-width="2"/>';
        const accent=name==='bandage'?'<g transform="scale(.46)">'+layer(items['prop:bow0'])+'</g>':medallion;
        const overlay='<g transform="translate('+ax+' '+ay+') scale('+aw/w+' '+ah/h+') translate('+(tx-x)+' '+(ty-y)+')">'+accent+'</g>';
        await raster('owned-'+kind+'-'+name,svg(i.artRect,parts.map(path).join('')+overlay));
      }
      if(name.startsWith('eyes_'))await raster('reverse-'+name,reverse(markup));
    }
  }
  for(const plate of ['lobby','exam'])await copyFile(base+'petvet-'+plate+'.png',target+plate+'.png');
  await writeFile(target+'metadata.json',JSON.stringify(meta));
  for(const size of [192,512])await sharp(target+'patient-puppy-happy.webp').resize(size,size,{fit:'contain',background:'#CEEFE9'}).flatten({background:'#CEEFE9'}).png().toFile(target+'app-'+size+'.png');
}
