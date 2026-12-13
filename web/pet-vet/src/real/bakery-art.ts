import {glaze,silhouettes,coverage} from './bakery-physics';
import { type Treat, type Bakery, type Point, trays, icing, candy, batter, liners, fillingColor, topY, flavorArt } from './bakery-model';

// Design-space attachment boxes copied from the native Storybook manifest.
const rects: Record<string,number[]> = {"batter":[48,52,304,100],"bell":[10,32,140,114],"bit_confheart":[-9,-7.5,18,17],"bit_confstar":[-9.6,-9,19.2,18.3],"bit_curl":[-10,-5.7,20,10.5],"bit_nonpareil":[-5,-5,10,10],"bit_sprinkle":[-10,-3.5,20,7],"bottle":[25.6,14,108.8,136.8],"bowl_back":[28,68,344,88],"bowl_front":[27.7,110.3,344.6,185.7],"butter":[14,84,132,66],"cake_body0":[130,355.8,340,206.4],"cake_body1":[172,266.7,256,166.6],"cake_body2":[208,192.1,184,131.8],"cake_frost0":[123.9,353.8,352.2,215.4],"cake_frost1":[166.1,264.7,267.8,175.6],"cake_frost2":[200.7,190.1,198.6,140.8],"cheeks":[110,172,180,67],"cone_choco":[166.2,391.4,267.4,198.6],"cone_cup":[172,398,256,158],"cone_pinkdip":[166.2,391.4,267.4,198.6],"cone_sugar":[192,398,216,198],"cone_waffle":[190,398,220,192],"counter":[0,0,1200,260],"cupcake_top":[146.7,326,306.6,106.7],"cust_bear":[16,0,368,440],"cust_bunny":[16,0,368,440],"cust_fox":[16,0,368,440],"cust_frog":[16,0,368,440],"cust_kitty":[16,0,368,440],"cust_panda":[16,0,368,440],"cust_piggy":[16,0,368,440],"cust_puppy":[16,0,368,440],"dial":[203,27,74,74],"eggs":[20,62,120,88],"eyes_blink":[110,194,180,45],"eyes_closed":[110,172,180,67],"eyes_happy":[110,184,180,55],"eyes_open":[110,172,180,67],"eyes_star":[110,170,180,69],"filler-b-kitchen-6":[-50,-50,100,100],"filler-b-kitchen-7":[-50,-50,100,100],"filler-b-kitchen-8":[-50,-50,100,100],"filler-b-top-1":[-50,-50,100,100],"filler-b-top-2":[-50,-50,100,100],"filler-b-top-3":[-50,-50,100,100],"filler-b-top-4":[-50,-50,100,100],"filler-b-top-5":[-50,-50,100,100],"filler-b-top-6":[-50,-50,100,100],"filler-b-top-7":[-50,-50,100,100],"filler-b-top-8":[-50,-50,100,100],"flour":[27.8,24,104.4,128.8],"frost_cloud1":[154,332,292,108],"frost_cloud2":[154,282,292,158],"frost_cloud3":[154,202,292,238],"frost_dome1":[156.9,354,286.7,102.3],"frost_dome2":[156.9,326,286.7,130.3],"frost_dome3":[156.9,254,286.7,202.3],"frost_swirl1":[155.8,339.9,288.4,92.7],"frost_swirl2":[155.8,289.8,288.4,142.8],"frost_swirl3":[155.8,215.5,288.4,217.1],"heartjar":[24,24,112,128],"liner":[168,418,264,114],"lump_butter":[274.7,76.47999999999999,50.6,77.44000000000001],"lump_egg":[130,83.6,148,74.80000000000001],"lump_flour":[103.9,60,82.2,106.7],"lump_milk":[108,88.4,184,79.2],"lump_sugar":[215.5,70.08,67.8,91.74000000000001],"milk":[44,16,72,138],"mouth_chew":[188,244,24,20],"mouth_o":[110,172,180,67],"mouth_open":[173.8,241.4,52.4,30.6],"mouth_smile":[184,248,32,10],"oven":[20,20,440,420],"oven_glass":[80,170,320,200],"pan":[-7.7,40,315.4,102],"pipingbag":[24,22,112,130],"plate":[64,492,472,94],"sauce":[-98,-96,196,148],"saucebottle":[44,8,72,144],"scoop":[-106.3,-92,212.6,139.3],"scoop_bits":[-106,-92,213,139],"scoop_chips":[-106,-92,213,139],"shaker":[31.1,22.1,97.8,127.9],"sugar":[28,17,104,137],"thought":[28,10,273.3,262],"top_banana":[-34,-34,68,68],"top_blueberry":[-36,-32,72,60],"top_bow":[-45.8,-23.8,91.6,65.5],"top_butterfly":[-46.1,-36,92.2,66.1],"top_candle":[-12.2,-60,24.4,104],"top_cane":[-28.7,-48.8,45.8,92.8],"top_cherries":[-34.4,-39.4,82.4,75.4],"top_cherry":[-28,-49.2,70.5,89.2],"top_chip":[-26.7,-30,53.4,58],"top_chocheart":[-38,-34.1,76,72.2],"top_chocolate":[-34,-28,68,56],"top_cloud":[-47,-34,91.3,56.7],"top_cookie":[-37.7,-37,76,75.3],"top_cream":[-38.6,-30,77.2,72.4],"top_crown":[-50,-40,100,72],"top_donut":[-38,-38,76,76],"top_flower":[-42.4,-42,84.8,80.7],"top_grapes":[-32,-50.5,64,96.5],"top_gumdrop":[-44,-36,88,72],"top_gummy":[-37.2,-39,74.4,82],"top_heart":[-40,-36,80,76],"top_horn":[-22,-50,44,98],"top_kiwi":[-36,-36,72,72],"top_lollipop":[-30,-44,60,90],"top_macaron":[-40,-32,80,62],"top_marshmallow":[-30,-29,60,57],"top_mint":[-40.1,-15.2,80.2,38.4],"top_mochi":[-39.7,-26,79.4,57],"top_orange":[-36,-36,72,72],"top_pearl":[-20,-20,40,40],"top_rainbow":[-59.1,-26,118.2,59.4],"top_raspberry":[-40,-45.4,80,85.4],"top_sparkle":[-42,-42,84,84],"top_star":[-42.3,-40,84.6,80.5],"top_strawberry":[-37.7,-52,75.4,96],"top_wafer":[-22.9,-46,45.8,92],"top_worm":[-40,-14.7,85,27.7],"tub":[2.7,30,154.6,120],"window":[0,0,320,260]};
export const svg=(body:string, vb='0 0 600 600')=>'<svg aria-hidden="true" focusable="false" viewBox="'+vb+'">'+body+'</svg>';
function tint(hex:string) {
  const [r,g,b] = [0,2,4].map(i=>parseInt(hex.slice(i,i+2),16));
  const rgb=(r:number,g:number,b:number)=>'rgb('+[r,g,b].map(Math.round).join(',')+')';
  return '--bk-main:#'+hex+';--bk-shade:'+rgb(r*.91,g*.86,b*.80)+';--bk-light:'+rgb(r*.52+253*.48,g*.52+248*.48,b*.52+238*.48);
}
export function layer(id:string, box=rects[id], color='') {
  const [x,y,w,h]=box;
  return '<use href="room/bakery-real/art.svg#'+id+'" x="'+x+'" y="'+y+'" width="'+w+'" height="'+h+'" style="'+(color?tint(color):'')+'"/>';
}
export const icon=(id:string,color='')=>svg(layer(id,rects[id],color),rects[id].join(' '));
export const topping=(id:string)=> (trays[4].includes(id)?'bit_':'top_')+id;
export function jar(i:number) {
  return svg(layer('bottle',[38,5,84,146],batter[i])+layer('top_'+flavorArt[i],[49,74,62,61]),'0 0 160 160');
}
export function filling(i:number) {
  return svg(layer('bowl_back',[9,51,142,42])+'<ellipse cx="80" cy="69" rx="59" ry="22" fill="#'+fillingColor[i]+'"/>'+
    layer('bowl_front',[9,71,142,64])+layer(['top_chip','top_cream','top_strawberry','top_orange','top_chocolate','top_mint'][i],[48,7,64,63],fillingColor[i]),'0 0 160 160');
}
// TreatView.BungeoppangArt bodyPath/glazePath are procedural, not in the atlas.
const body='M112 398C122 334 192 298 268 300C334 302 376 334 404 368C432 344 468 306 484 322C496 342 486 374 472 396C490 422 494 450 482 466C464 482 432 452 404 426C372 464 320 494 256 492C192 490 142 466 124 432Q108 416 112 398Z';
export const fish=(t:Treat)=>'<path d="M222 310Q242 274 268 296Q294 272 314 306Q344 288 358 330L222 326Z" fill="#E09542" stroke="#9F542B" stroke-width="6"/>'+
  '<path d="'+body+'" fill="#F6BB61" stroke="#AB632F" stroke-width="10"/>'+
  '<path d="M402 372L453 348M410 396H458M405 415L450 443M224 325Q260 390 222 476M273 326L368 429M250 359L341 456M256 404L307 463M258 390L318 330M265 439L357 347M291 465L386 372" stroke="#D68B40" stroke-width="9" fill="none" stroke-linecap="round"/>'+
  '<path d="M151 380Q170 353 189 380" fill="none" stroke="#714024" stroke-width="10" stroke-linecap="round"/><ellipse cx="165" cy="409" rx="17" ry="9" fill="#ED9076"/><ellipse cx="120" cy="406" rx="13" ry="10" fill="#'+fillingColor[Math.max(0,t.shape)]+'"/>';

let counter=0;
const poly=(ps:Point[])=>ps.map(p=>p.x+','+p.y).join(' ');
export function treat(t:Treat,small=false,plate=true,owns:(id:string)=>boolean=()=>false) {
  const fruit=t.kind==='bungeoppang', cream=icing[Math.max(0,t.color)], flavor=batter[Math.max(0,t.flavor)];
  const uid='bk-stroke-'+(++counter);
  let cake=plate?layer('plate',[64,fruit?450:492,472,94]):'';
  let frost='';
  if(fruit) {
    cake+=fish(t);
    if(owns('bakery/goldenBungeo'))cake+=layer('top_crown',[146,271,74,63],'FFE378')+layer('top_sparkle',[112,285,30,30],'FFF29C');
    frost='<path d="'+glaze+'" fill="#'+cream+'" stroke="#BE7757" stroke-width="5"/>';
  } else if(t.kind==='cake') {
    for(let i=0;i<Math.max(1,t.shape);i++) {
      cake+=layer('cake_body'+i,undefined,flavor);
      frost+=layer('cake_frost'+i,undefined,cream);
    }
  } else {
    cake+=layer('cupcake_top',undefined,flavor)+layer('liner',undefined,liners[Math.max(0,t.shape)]);
    if(t.rings)cake+=layer('frost_'+['swirl','cloud','dome'][t.style]+t.rings,undefined,cream);
  }
  if(t.color>=0 && frost) {
    if(t.spread)cake+=frost;
    else if(t.strokes.length) {
      const marks=t.strokes.map(s=>'<polyline points="'+poly(s)+'" fill="none" stroke="white" stroke-width="136" stroke-linecap="round" stroke-linejoin="round"/>').join('');
      cake+='<defs><mask id="'+uid+'">'+marks+'</mask></defs><g mask="url(#'+uid+')">'+frost+'</g>';
    }
  }
  if(t.color>=0&&frost&&t.strokes.length){
    const paths=silhouettes(t).map(v=>'<path transform="matrix('+v.matrix.join(' ')+')" d="'+v.path+'"/>').join('');
    const texture=t.strokes.map(row=>'<polyline points="'+poly(row)+'" stroke="var(--bk-shade)" stroke-width="9"/><polyline transform="translate(0 -5)" points="'+poly(row)+'" stroke="var(--bk-light)" stroke-width="5"/>').join('');
    cake+='<defs><clipPath id="'+uid+'-ridge">'+paths+'</clipPath></defs><g style="'+tint(cream)+'" clip-path="url(#'+uid+'-ridge)" fill="none" stroke-linecap="round" stroke-linejoin="round">'+texture+'</g>';
  }
  if(!small&&t.color>=0&&frost&&!t.spread){
    const r=Math.max(9,45*(1-coverage(t)));
    cake+=layer('top_cream',[300-r,topY(t)-r,r*2,r*2],cream);
  }
  if(t.kind==='cake'&&t.crown) {
    const y=topY(t), dx=[52,39,28][Math.max(1,t.shape)-1];
    for(let i=-2;i<=2;i++)cake+=layer(i%2?'top_strawberry':'top_cream',[279+dx*i,y-45+Math.abs(i)*4,42,46],'FFF8EC');
    if(owns('bakery/strawberryCrown'))cake+=layer('top_crown',[252,y-89,96,70],'FFD352')+layer('top_strawberry',[284,y-76,32,38])+layer('top_sparkle',[231,y-86,32,32],'FFF29C');
  }
  for(const d of t.drops)cake+='<g transform="translate('+d.x+' '+d.y+') rotate('+d.rot+') scale('+d.scale+')">'+layer(topping(d.name),undefined,candy[d.color])+'</g>';
  return svg(cake,small?'42 '+Math.max(20,topY(t)-108)+' 516 '+(592-Math.max(20,topY(t)-108)):'0 0 600 600');
}

export function bowl(s:Bakery,stream='',landing=200) {
  const t=s.t;
  const lumps=Object.entries(s.pours).map(([k,amount])=>{
    const key='lump_'+(k==='eggs'?'egg':k),[x,y,w,h]=rects[key];
    const f=Math.sqrt(amount);
    return layer(key,[x+w*(1-f)/2,y+h*(1-f),w*f,h*f]);
  }).join('');
  const marbling=s.pool?.blobs.map(b=>{
    const r=b.r*152*(1-b.mix);
    return '<ellipse cx="0" cy="0" rx="'+r*(1+Math.hypot(b.vx,b.vy))+'" ry="'+r*.64+'" transform="translate('+(200+b.x*152)+' '+(125+b.y*75)+') rotate('+Math.atan2(b.vy,b.vx)*57.3+')" fill="#'+b.raw+'"/>';
  }).join('');
  const q=s.pool?.spoon;
  const fluid=stream?'<g class="bk-flow" transform="translate('+landing+' 0)"><path d="M-16 -18 Q-2 20 0 101" fill="none" stroke="'+(stream==='milk'?'#FFFAEB':'#FFF1CD')+'" stroke-width="13" stroke-linecap="round" stroke-dasharray="'+(stream==='milk'?'90 3':'3 15')+'"/><ellipse cx="0" cy="100" rx="24" ry="8" fill="#fff9eb"/></g>':'';
  const batterLayer=t.flavor>=0?layer('batter',undefined,batter[t.flavor]):'';
  const spoon='<g class="bk-spoon"><path d="M209 126L308 4" stroke="#985432" stroke-width="24" stroke-linecap="round"/><path d="M209 126L308 4" stroke="#E6AB67" stroke-width="15" stroke-linecap="round"/><ellipse cx="208" cy="124" rx="24" ry="32" fill="#DF9957" stroke="#985432" stroke-width="5" transform="rotate(40 208 124)"/></g>';
  const inside=batterLayer+(s.mixed===1?'':marbling||lumps);
  const spoonPose=q?'<g transform="translate('+(q.x*142)+' '+(q.y*45-30)+') rotate('+(q.x*35)+' 208 124)">'+spoon+'</g>':spoon;
  return svg(layer('bowl_back')+inside+fluid+(t.flavor>=0?spoonPose:'')+layer('bowl_front'),'0 -16 400 326');
}

export function oven(s:Bakery,gold=false,stream=false) {
  const p=s.heat/3, fill=s.pour/2.4, color=batter[s.t.flavor];
  let pan=layer('pan',[101,288,278,69]);
  if(s.t.kind==='bungeoppang')pan=p>=.8?'<g transform="translate(61 -6) scale(.6 .75)">'+fish(s.t)+'</g>':'<path transform="translate(61 -6) scale(.6 .75)" d="'+body+'" fill="'+(gold?'#9C6314':'#35303E')+'" stroke="'+(gold?'#FFF3B8':'#787085')+'" stroke-width="18"/>';
  else if(s.t.kind==='cupcake')pan=layer('liner',[163,266,154,89],liners[Math.max(0,s.t.shape)]);
  const h=fill*(25+p*67);
  const dough=s.t.kind==='bungeoppang'?'<path transform="translate(241 259) scale('+(fill*.6)+' '+(fill*.75)+') translate(-300 -353)" d="'+body+'" fill="#'+(p>.8?'EB9F4F':color)+'"/>':
    layer('batter',s.t.kind==='cupcake'?[162,292-h,156,h]:[113,313-h,254,h],p>.8?'DEA366':color);
  return svg(layer('oven')+'<g transform="rotate('+(p*360)+' 240 64)">'+layer('dial')+'</g>'+
    (s.t.shape<0?'':pan+(fill&&!(s.t.kind==='bungeoppang'&&p>=.8)?dough:''))+
    (stream?'<g class="bk-flow"><path d="M208 92 Q242 117 240 272" fill="none" stroke="#'+color+'" stroke-width="18" stroke-linecap="round" stroke-dasharray="75 4"/></g>':''),'0 0 480 466');
}
