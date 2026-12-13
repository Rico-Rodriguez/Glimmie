// Run from web/pet-vet after npm ci. The client never imports the large native manifests.
const sharp = require('sharp');
const fs = require('node:fs');
const base = '../../App/Resources/Games/Storybook/';
const read = name => JSON.parse(fs.readFileSync(base + 'storybook-' + name + '.json', 'utf8'));
const dress = read('dressup'), fairy = read('fairies').items, spa = read('spa').items, salon = read('salon').items;
const paths = parts => parts.map(p => '<path d="'+p.d+'" fill="'+(p.fill || 'none')+'" fill-rule="evenodd" stroke="'+(p.stroke || 'none')+'" stroke-width="'+(p.strokeWidth || 0)+'" stroke-linecap="round" stroke-linejoin="round" opacity="'+(p.opacity ?? 1)+'"/>').join('');
const item = id => paths(dress.items[id].parts.filter(p => p.role !== 'hairSplitFront'));
const place = (inner, x, y, scale = 1) => '<g transform="translate('+x+' '+y+') scale('+scale+')">'+inner+'</g>';
const fit = (obj, x, y, width, height = width) => {
  const [a,b,w,h] = obj.artRect || obj.bbox;
  const scale = Math.min(width / w, height / h);
  return place(paths(obj.parts), x - (a + w/2)*scale, y - (b + h/2)*scale, scale);
};
const art = (game) => {
  const dir = 'public/game-art/' + game + '/';
  fs.mkdirSync(dir, {recursive:true});
  return async (key, inner, box = [0,0,900,900], pixels = 540) => {
    const src = '<svg xmlns="http://www.w3.org/2000/svg" width="'+pixels+'" height="'+pixels+'" viewBox="'+box.join(' ')+'">'+inner+'</svg>';
    await sharp(Buffer.from(src), {density:144}).resize(pixels).webp({quality:92,alphaQuality:100}).toFile(dir+key+'.webp');
  };
};
const colors = ['#df6a86','#8c7bc3','#41aca5','#ef994b'];
function doll({back='hb_twintails',front='hf_wispy',outfit='d_aline',shoes='sh_maryjane',skin='#f7c7a5',eyes='e_sparkle',blush='b_rosy',hair}={}) {
  const tint = s => s.replaceAll('#F3B397',skin).replaceAll('#E9AE86',skin);
  const hairPart = s => hair ? s.replaceAll('#764F40',hair[0]).replaceAll('#8F5A3E',hair[1]).replaceAll('#614E4A',hair[2]) : s;
  const body = dress.body.filter(p=>!p.role.startsWith('under') && p.role!=='grip');
  return hairPart(item(back)) + tint(paths(body)) + item(shoes)+item(outfit) + tint(item('face_round')) +
    item('br_soft')+item(blush)+item('n_button')+item(eyes)+item('m_grin')+hairPart(item(front));
}
function pet(id,x,y,size) {
  const obj = dress.pets[id];
  const eyes = {kitty:[215,382,325,22],puppy:[226,374,349,20],bunny:[234,366,376,18]}[id];
  if (!eyes) return fit(obj,x,y,size);
  const [left,right,cy,r] = eyes;
  const [a,b,w,h] = obj.bbox, scale = size/Math.max(w,h);
  const ink = [left,right].map(cx=>'<circle cx="'+cx+'" cy="'+cy+'" r="'+r+'" fill="#334761"/><circle cx="'+(cx-4)+'" cy="'+(cy-7)+'" r="5.5" fill="#fff9de"/>').join('');
  return fit(obj,x,y,size).replaceAll('#729674','#334761') + place(ink,x-(a+w/2)*scale,y-(b+h/2)*scale,scale);
}
const star = (x,y,r,color='#ffd56f') => place('<path fill="'+color+'" d="M0 -50 L15 -16 51 -14 24 10 31 48 0 29 -31 48 -24 10 -51 -14 -15 -16Z"/>',x,y,r/50);
module.exports={sharp,fs,art,paths,read,dress,spa,salon,fairy,item,place,fit,colors,doll,pet,star};
