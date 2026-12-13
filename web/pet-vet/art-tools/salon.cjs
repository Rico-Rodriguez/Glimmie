const {art,fit,doll,star,salon,item} = require('./character.cjs');
const draw = art('salon'), frame = [112,24,800,800];
const client = (back='hb_bob',front='hf_classic')=>
  '<rect x="126" y="35" width="772" height="780" rx="148" fill="#ffedcf" stroke="#e7b782" stroke-width="14"/>'+
  fit(salon['chair-back'],512,592,570,575)+doll({back,front,outfit:'d_sailor',skin:'#d59970'})+
  fit(salon.cape,512,694,432,327);
(async()=>{
  await draw('client',client(),frame);
  for(const [id,back] of [['bob','hb_bob'],['curls','hb_curly'],['braids','hb_braids'],['twin','hb_twintails']]) {
    await draw(id,client(back),frame);
  }
  for(const [id,base,shade,deep] of [['berry','#c75a76','#a4405d','#7d354e'],['ocean','#4da7b8','#388699','#295f77'],['lilac','#a484ce','#7959a1','#613e7e'],['honey','#edb957','#ce8747','#ab633d']]) {
    await draw(id,item('hf_classic').replaceAll('#8F5A3E',base).replaceAll('#764F40',shade).replaceAll('#614E4A',deep),[262,95,500,500],390);
  }
  for (const id of ['bow','butterfly','star','heart','pearl','flower','daisy','ribbon','daenggi','leaf','scrunchie','heartJewel']) {
    await draw(id.toLowerCase(),fit(salon['clip-'+id],450,450,825),undefined,168);
  }
  for(const [i,c] of ['#ffc8d2','#b2ebdc','#d8c9fe','#fbdf92'].entries()) {
    const foam = [[362,223,49],[428,181,62],[499,202,71],[593,189,53],[650,222,36],[554,141,38],[379,138,16],[663,155,25]].map(([x,y,r])=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+c+'" stroke="#fffaf0" stroke-width="6"/><circle cx="'+(x-.32*r)+'" cy="'+(y-.37*r)+'" r="'+(.24*r)+'" fill="#fff"/>').join('');
    await draw('foam-'+i,foam,[312,0,400,400],260);
  }
  await draw('rinse',client()+fit(salon['tool-shower'],719,156,198)+[0,1,2,3,4].map(i=>'<path stroke="#60bbd4" stroke-width="10" stroke-linecap="round" d="M'+(610+i*20)+' 194l-62 94"/>').join(''),frame);
  for (const [key,tool] of [['comb','comb'],['towel','towel'],['dryer','dryer'],['star-dryer','star-dryer']]) {
    await draw(key,client()+fit(salon['tool-'+tool],760,570,245)+star(312,269,36)+star(695,188,49)+star(644,110,22),frame);
  }
})();
