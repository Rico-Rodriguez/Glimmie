const {art,paths,dress,fairy,item,place,fit,colors,doll,pet,star} = require('./character.cjs');
const draw = art('dress-up'), frame = [62,0,900,900];
const full = (id,inner) => draw(id,inner,frame);
const petals = color => '<g fill="'+color+'">'+[0,72,144,216,288].map(a=>'<ellipse transform="rotate('+a+')" cy="-20" rx="14" ry="22"/>').join('')+'<circle r="12" fill="#ffc74a"/></g>';
const heart = '<path d="M0 35Q-65 -10 -33 -29Q-15 -40 0 -18Q15 -40 33 -29Q65 -10 0 35" fill="#ef6785"/>';
const spots=[[185,410,-33],[301,203,-8],[439,130,0],[579,190,7],[709,285,16]];
const nails = f => spots.map(([x,y,a],i)=>'<g transform="translate('+x+' '+y+') rotate('+a+')">'+f(i)+'</g>').join('');
const polish = color => '<rect x="-41" y="-25" width="82" height="99" rx="35" fill="'+color+'"/><path d="M-25 8 Q-22 -8 -8 -8" fill="none" stroke="white" stroke-width="8" stroke-linecap="round"/>';
const hand = '<path d="M240 401 Q396 338 669 345 Q771 372 742 576 Q716 763 605 797 L315 797 Q216 748 143 509Z" fill="#f6bc95"/>'+nails(()=>'<rect x="-58" y="-41" width="116" height="357" rx="58" fill="#f6bc95"/>')+nails(()=>polish('#ffe3d5'))+'<rect x="251" y="746" width="426" height="114" rx="53" fill="#70b8ab"/><path d="M291 797 H640" stroke="#fdf0d3" stroke-width="21" stroke-linecap="round"/>'+star(464,796,48);
(async()=>{
  await full('girl',doll());
  await full('dancer',doll({back:'hb_buns',front:'hf_swept',skin:'#c68560',outfit:'d_ballerina',shoes:'sh_ballet'}));
  await full('friend',doll({back:'hb_braids',front:'hf_classic',outfit:'d_sun',skin:'#db936a'}));
  await draw('closeup',doll({back:'hb_bob',front:'hf_classic',blush:'b_soft'}),[242,92,540,540]);
  await draw('hand',hand);
  const designs = [star(0,0,28),place(heart,0,0,.66),place(petals('#fff7e3'),0,0,.68),'<circle r="19" fill="#fff9d1"/><circle r="9" fill="#54a5b4"/>'];
  for(const [i,color] of colors.entries()) {
    await draw('polish-'+i,nails(()=>polish(color)),undefined,428);
    await draw('sticker-'+i,nails(()=>place(designs[i],0,27)),undefined,428);
  }
  for (const id of ['d_star','d_mermaid','d_tulip','d_party','d_rainbow','d_magic','d_ballerina','d_hearts','sh_bunny','sh_boots','sh_rain','sh_glitter','h_crown','h_bigbow','h_sunflower','h_starcrown','p_teddy','p_wand','p_flower','p_book','p_cocoa','p_cupcake','p_bubbles','p_icecream','g_heart','g_star','g_round','g_sun']) {
    const box = {d:[352,500,320,320],sh:[382,704,260,260],h:[232,-125,560,560],p:[578,462,228,228],g:[332,232,360,360]}[id.split('_')[0]];
    await draw(id.replace('_','-'),item(id),box,300);
  }
  for (const id of ['b_hearts','b_freckles','b_stars','b_lines','mk_moon','mk_gems','mk_glitter','mk_rainbow']) {
    const deco = id.startsWith('mk') ? place(item(id),0,28) : item(id);
    await draw(id.replace('_','-'),deco,[342,291,340,340],320);
  }
  for (const id of ['kitty','bunny','puppy','unicorn']) await draw(id,pet(id,450,450,860),undefined,350);
  for (const id of ['bow','flower','crown','starClip']) await draw(id.toLowerCase(),fit(fairy['acc-'+id],450,450,790),undefined,166);
  const icons=[star(0,0,45),heart,petals('#ff9bb4'),'<circle r="35" fill="#97dec8"/><circle r="13" fill="#fff9d1"/>'];
  for(const [i,c] of colors.entries()) {
    const rim = '<rect x="20" y="20" width="860" height="860" rx="94" stroke="'+c+'" stroke-width="29" fill="none"/>';
    await draw('frame-'+i,rim+[[65,65],[835,65],[65,835],[835,835]].map(([x,y])=>place(icons[i],x,y)).join(''));
    await draw('cheer-'+i,[[88,215],[85,576],[770,89],[812,347],[796,643],[183,82]].map(([x,y],j)=>place(icons[i],x,y,j%2?.67:1)).join(''));
  }
})();
