/* global LaneA */
(() => {
"use strict";
const A=LaneA, holder=document.querySelector("#app");
const P={paper:"#FDF8EE",oat:"#F4EBD9",sand:"#E6D7BC",ledge:"#D8C5A3",wood:"#C9A47A",darkwood:"#A8825A",
  ink:"#2E4057",sky:"#74B3E0",ice:"#DCEEFB",blue:"#4E8EC0",rose:"#E2857E",berry:"#D4829C",
  blush:"#F6DEE6",wine:"#B2607A",peach:"#F3B397",apricot:"#FCE8D2",mint:"#8EC7BA",
  sage:"#8CB88E",leaf:"#67946A",pale:"#DDF0DE",gold:"#F4CF65",ochre:"#D9AE3B",lilac:"#8E9ED6"};
const rect=(x,y,w,h,fill,r=0,stroke="none",sw=0)=>'<rect x="'+x+'" y="'+y+'" width="'+w+'" height="'+h+'" rx="'+r+'" fill="'+fill+'" stroke="'+stroke+'" stroke-width="'+sw+'"/>';
const e=(x,y,rx,ry,f,stroke="none",sw=0)=>'<ellipse cx="'+x+'" cy="'+y+'" rx="'+rx+'" ry="'+ry+'" fill="'+f+'" stroke="'+stroke+'" stroke-width="'+sw+'"/>';
const p=(d,f="none",s="none",w=0)=>'<path d="'+d+'" fill="'+f+'" stroke="'+s+'" stroke-width="'+w+'" stroke-linecap="round" stroke-linejoin="round"/>';
const tr=(x,y,k,b)=>'<g transform="translate('+x+' '+y+') scale('+k+')">'+b+"</g>";
const arc=(x,y,w,h,c,s="none",l=0)=>p("M"+x+" "+(y+h)+"V"+(y+w/2)+"A"+w/2+" "+w/2+" 0 0 1 "+(x+w)+" "+(y+w/2)+"V"+(y+h)+"Z",c,s,l);
const sparkle=(x,y,k,c)=>tr(x,y,k,p("M0 -23Q3 -3 23 0Q3 4 0 23Q-3 4 -23 0Q-3 -3 0 -23",c));
const cup=()=>p("M-36 -15H30L23 23Q-2 38 -29 23Z",P.peach)+p("M30 -9C59 -15 56 18 25 18","none",P.wine,7)+e(-2,35,47,6,P.wood)+e(-3,-15,33,8,P.oat)+p("M-9 -23Q-22 -36 -7 -46M11 -23Q-2 -37 14 -49","none",P.paper,4);
const bow=()=>p("M-4 -5Q-52 -45 -39 5Q-48 36 -2 13Q46 39 39 4Q49 -37 4 -5Z",P.berry,P.wine,5)+rect(-9,-11,18,26,P.rose,6);
const eyes=(smile=false)=>p(smile?"M-40 -4Q-30 -16 -20 -4M20 -4Q30 -16 40 -4":"M-37 -6h1M36 -6h1","none",P.ink,smile?5:14)+(!smile?e(-39,-9,2,2,P.paper)+e(33,-9,2,2,P.paper):"")+p("M-10 19Q0 "+(smile?37:29)+" 10 19","none",P.wine,4);
const bust=(skin=P.peach,hair="#785344",dress=P.berry,happy=false,outfit=false)=>e(0,124,89,15,P.darkwood)+p("M-79 91L-59 53Q-38 38 -18 36H18Q42 43 62 56L81 91L62 101L52 82V123H-51V82L-62 101Z",outfit?P.blue:dress)+p("M-51 111H51V123H-51Z",outfit?P.sky:P.wine)+e(0,-5,77,83,hair)+e(-57,8,17,24,skin)+e(57,8,17,24,skin)+e(0,6,60,66,skin)+p("M-60 7Q-67 -71 -11 -80Q51 -95 65 -22Q29 -19 1 -45Q-19 -6 -60 7Z",hair)+e(-39,13,11,6,P.rose)+e(39,13,11,6,P.rose)+eyes(happy);
const fairy=(idx,happy)=>{const c=[P.berry,P.sky,P.rose,P.lilac][idx%4]; return e(0,114,80,10,P.darkwood)+p("M-12 51Q-88 41 -106 -24Q-60 -44 -12 20Q16 -51 99 -25Q94 42 11 52",P.paper,c,6)+p("M-8 46Q-84 53 -67 87Q-42 101 -6 65Q38 100 65 84Q82 54 8 46",c)+tr(0,-9,.83,bust([P.peach,"#A86850","#F1BC92","#C78666"][idx%4],["#6A473F","#413746","#7B5449","#413746"][idx%4],c,happy));};
const icons={
  tea:cup,clip:bow,
  swing:()=>p("M-35 28L-28 -40H28L35 28M-20 -32V17M20 -32V17","none",P.darkwood,7)+rect(-26,16,52,12,P.wood,4),
  brush:()=>p("M-34 39L17 -19","none",P.wood,13)+p("M8 -18Q32 -58 44 -36Q40 -13 16 -8Z",P.berry,P.wine,3),
  bubble:()=>e(-17,10,18,18,P.ice,P.blue,4)+e(21,-19,23,23,P.ice,P.blue,4)+e(15,-27,6,3,P.paper)+e(-7,-6,5,3,P.paper),
  comb:()=>rect(-42,-19,83,16,P.wood,5)+[-35,-23,-11,1,13,25,37].map(x=>rect(x,-7,7,29,P.darkwood,3)).join(""),
  shower:()=>p("M-40 33Q-11 38 -14 13L-17 -18Q-17 -32 -5 -33H12","none",P.blue,10)+p("M5 -42Q29 -51 39 -26L43 -13L15 -4Z",P.sky,P.blue,4)+p("M21 2L24 13M33 -1L42 9M46 -5L54 2","none",P.sky,4),
  duck:()=>e(3,12,42,24,P.gold)+e(-23,-14,21,21,P.gold)+p("M-42 -14L-58 -7L-42 1Z",P.rose)+e(-30,-19,3.4,3.4,P.ink)+p("M-1 9Q15 -9 38 6Q23 31 -3 23Z",P.ochre),
  cucumber:()=>[-20,19].map((x,i)=>e(x,i?9:-8,26,25,P.leaf)+e(x,i?9:-8,19,18,P.pale)+e(x,i?9:-8,4,8,P.leaf)).join(""),
  towel:()=>rect(-41,-23,82,54,P.paper,11,P.wood,4)+rect(17,-18,18,44,P.mint,6)+p("M-32 17H10","none",P.sand,5),
  sponge:()=>rect(-41,-23,82,49,P.gold,17,P.ochre,4)+e(-20,-3,5,5,P.ochre)+e(6,9,5,5,P.ochre)+e(23,-8,6,4,P.ochre),
  lip:()=>p("M-12 -22L15 -44V-3H-12Z",P.rose,P.wine,3)+rect(-15,-9,32,48,P.wine,5)+rect(-16,2,34,9,P.gold,3),
  polish:()=>rect(-20,-38,39,30,P.wine,6)+rect(-34,-10,68,46,P.berry,11,P.wine,4)+e(0,12,12,10,P.paper)+sparkle(33,-24,.47,P.gold),
  paw:()=>e(0,16,25,22,P.wine)+e(-28,-9,11,13,P.berry)+e(-10,-23,11,13,P.berry)+e(12,-23,11,13,P.berry)+e(30,-8,10,13,P.berry),
  house:()=>rect(-32,-3,64,42,P.peach,4)+p("M-45 3L0 -40L45 3Z",P.wine)+arc(-11,9,22,30,P.paper)+rect(18,8,8,12,P.ice,2),
  watering:()=>rect(-31,-12,52,41,P.mint,12,P.leaf,4)+p("M15 8L42 -15L48 -10L24 20Z",P.mint,P.leaf,4)+p("M-30 -4Q-57 -15 -49 20L-32 21","none",P.leaf,5),
  runway:()=>p("M-47 -36H47V-26H-47Z",P.darkwood)+p("M-44 -26H-7Q-14 12 -44 29ZM44 -26H7Q14 12 44 29Z",P.wine)+p("M-12 -10H12L40 39H-40Z",P.rose)+sparkle(0,-11,.55,P.gold),
  album:()=>rect(-41,-30,82,63,P.blue,8)+rect(-30,-24,64,44,P.ice,4)+p("M-28 17L-9 -3L4 8L17 -9L31 17Z",P.sage)+e(12,-12,6,6,P.gold),
  outfit:()=>p("M-25 -32L-11 -36Q0 -13 11 -36L25 -32L16 -6L41 36H-41L-16 -6Z",P.berry,P.wine,4)+p("M-16 -5H16","none",P.gold,6),
  walk:()=>e(-18,14,10,21,P.wine)+e(15,-13,10,21,P.wine),
  camera:()=>rect(-44,-23,87,58,P.blue,9)+rect(-25,-32,24,12,P.blue,4)+e(0,6,20,20,P.ice)+e(0,6,10,10,P.ink)+e(27,-11,5,5,P.gold),
  next:()=>p("M-27 0H26M7 -18L28 0L7 18","none",P.ink,8),
  back:()=>p("M27 0H-26M-7 -18L-28 0L-7 18","none",P.ink,8),
  replay:()=>p("M-25 0a25 25 0 1 1 9 19M-25 0v-20M-25 0h20","none",P.ink,7),
  ok:()=>p("M-27 2L-9 18L29 -19","none",P.leaf,9)
};
const pic=(id,x,y,k=1)=>tr(x,y,k,(icons[id]??icons.ok)());
function btn(type,id,label,x,y,w,h,art,{color=P.paper,edge=P.sand,pulse=false,tag=""}={}){
  return '<g role="button" tabindex="0" class="hit '+(pulse?"hint":"")+'" aria-label="'+label+'" data-event="'+type+'" data-id="'+id+'" '+tag+'>'+
    rect(x,y,w,h,"transparent",12,'none')+
    rect(x,y+6,w,h,P.ledge,16)+rect(x,y,w,h,color,16,edge,3)+art+"</g>";
}
function area(id,label,x,y,w,h,content,selected){
  return '<g role="button" tabindex="0" class="hit target'+(selected?' active':'')+'" aria-label="'+label+'" data-event="apply" data-id="'+id+'">'+
  rect(x,y,w,h,"transparent",22)+content+(selected?p("M"+(x+w/2-27)+" "+(y+h-6)+"h54","none",P.ochre,8):"")+"</g>";
}
const heading=(s)=>s.chapter==="dress"?(s.door?A.doors.find(d=>d.id===s.door).label:"Dress Up"):A.rooms[s.chapter].title;
const trim=(wall,floor)=>rect(-1200,0,3600,780,wall)+rect(-1200,562,3600,218,floor)+rect(-1200,552,3600,12,P.sand)+
  Array.from({length:14},(_,i)=>rect(-360+i*148,0,2,552,P.sand)).join("")+
  [607,651,700,751].map(y=>rect(-1200,y,3600,2,P.darkwood)).join("");
function windowArt(x,y,k=1){
  return tr(x,y,k,arc(0,0,214,204,P.wood)+arc(12,12,190,176,P.ice)+e(143,74,28,28,P.gold)+
   p("M12 138Q61 100 113 135Q157 100 202 142V188H12Z",P.sage)+rect(101,21,11,169,P.paper)+rect(12,108,190,9,P.paper)+rect(-8,188,230,17,P.darkwood,4));
}
const beam=()=>p("M250 175L375 202L895 735H679Z", "#FDF3DC");
function count(s,x,y){
  const list=A.goal(s);return list.map((id,i)=> e(x+22*i,y,5,5,i<s.step?P.leaf:i===s.step?P.ochre:P.ledge)).join("");
}
function token(s,x,y,{vertical=false}={}){
  const id=A.goal(s)[s.step];
  const w=vertical?114:142,h=100;
  return rect(x-6,y+h+2,w+12,12,P.darkwood,4)+rect(x,y,w,h,P.paper,18,P.wood,4)+
    pic(id,x+w/2,y+46,.82)+count(s,x+w/2-(A.goal(s).length-1)*11,y+83);
}
function tray(s,ids=A.tools(s)){
  const sx=600-ids.length*73;
  return rect(sx-18,653,ids.length*146+33,127,P.wood,20)+rect(sx-18,653,ids.length*146+33,13,P.darkwood,4)+
   ids.map((id,i)=>btn("tool",id,A.names[id],sx+i*146,668,128,96,pic(id,sx+i*146+64,714,1),
      {color:s.armed===id?P.ice:P.paper,edge:s.armed===id?P.blue:s.feedback==="match"&&id===A.goal(s)[s.step]?P.ochre:P.sand})).join("");
}
function finish(s,centre=600){
  const x=centre-76;
  return rect(x-63,654,278,126,P.wood,20)+btn("next","next",s.chapter==="dress"?"Return to dressing room":"Meet next visitor",x,670,150,91,pic(s.chapter==="dress"?"back":"next",x+75,715,.87),{color:P.pale,edge:P.leaf})+
    (s.door==="runway"?btn("retry","retry","Try another outfit",x+164,670,108,91,pic("replay",x+218,715,.83)):"");
}
function top(s){
  const show=s.chapter==="dress"&&s.door;
  return show?rect(27,25,98,108,P.wood,18)+btn("back","back",s.chapter==="dress"?"Back to dressing room":"Restart this chapter",35,29,90,90,pic("back",80,74,.79)):"";
}
function hall(s){
  let b=trim(P.apricot,P.wood)+windowArt(484,58,1.08)+beam()+e(600,584,286,64,P.blush)+
    rect(438,554,324,30,P.darkwood,8)+rect(466,560,25,48,P.wood,4)+rect(706,560,25,48,P.wood,4)
    +tr(600,431,1.35,bust(P.peach,"#735345",[P.berry,P.sky,P.sage][s.look],true))+rect(458,592,284,38,P.wood,8);
  const doors=[
    ["makeup",112,152,P.blush],["nails",112,359,P.oat],["pets",112,565,P.pale],
    ["runway",902,152,P.blush],["gallery",902,359,P.ice],["playhouse",902,565,P.pale]];
  for(const [id,x,y,color] of doors){
    const d=A.doors.find(d=>d.id===id);
    let a="";
    if(id==="makeup"){
      a=arc(35,0,113,99,P.wood)+arc(43,7,97,82,P.ice)+p("M59 64L120 27L128 37L73 73Z",P.paper)+
         rect(4,99,173,28,P.wood,7)+rect(15,125,14,20,P.darkwood,3)+rect(151,125,14,20,P.darkwood,3)+pic("lip",104,83,.80);
    }else if(id==="nails"){
      a=rect(8,80,166,30,P.wood,8)+rect(19,108,16,40,P.darkwood,3)+rect(148,108,16,40,P.darkwood,3)+
        rect(30,56,120,29,P.blush,14,P.wine,3)+pic("polish",92,42,1.02);
    }else if(id==="pets"){
      a=e(91,111,86,27,P.darkwood)+e(91,96,86,34,P.wine)+e(91,84,76,33,P.blush)+
        e(57,80,29,20,P.berry)+pic("paw",102,70,1.04);
    }else if(id==="runway"){
      a=arc(16,1,150,142,P.darkwood)+arc(25,10,132,131,P.blush)+p("M25 61H82Q75 110 25 123ZM157 61H100Q107 110 157 123Z",P.wine)+
        p("M81 97H101L126 140H57Z",P.rose)+sparkle(92,77,.50,P.gold)+rect(12,135,160,11,P.wood,3);
    }else if(id==="gallery"){
      a=rect(18,18,148,112,P.sand,9)+rect(25,25,134,98,P.ice,8,P.wood,4)+
        rect(5,126,173,15,P.darkwood,4)+pic("album",92,75,1.24);
    }else{
      a=arc(11,-6,161,146,P.darkwood)+arc(20,3,143,133,P.mint)+rect(25,128,133,13,P.wood,4)+
        e(140,103,6,6,P.ochre)+pic("house",92,75,1.07);
    }
    b+='<g class="hit fixture" tabindex="0" role="button" aria-label="'+d.label+'" data-event="open" data-id="'+id+'">'+
      tr(x,y-8,1,rect(0,-6,182,155,"transparent")+a)+'</g>';
  }
  // Visible objects make the room feel like a place, not six disconnected cells.
  b+=e(600,671,104,15,P.darkwood)+btn("wardrobe","wardrobe","Change the doll’s outfit",528,587,144,90,pic("outfit",600,632,.73),{color:P.oat,edge:P.wood});
  return b;
}
function secondary(s){
  const d=A.doors.find(x=>x.id===s.door), h=s.phase==="delight", a=s.armed, x=600;
  let b=trim(s.door==="runway"?P.blush:P.apricot,P.wood)+windowArt(778,47)+
    e(600,588,273,45,s.door==="runway"?P.rose:P.oat);
  let content="";
  switch(s.door){
    case "nails": // Hand is never the navigation icon. Only the work surface shows fingertips.
      content=rect(336,472,528,105,P.wood,27)+rect(412,390,376,112,P.blush,43,P.wine,5)+
         e(596,469,114,20,P.berry)+p("M493 473Q489 454 504 448L509 405Q521 389 538 397L551 430L560 370Q572 349 588 367L590 419L608 361Q624 341 638 362L632 420L654 378Q670 363 682 385L674 429L697 406Q712 397 722 413Q726 435 704 462Q685 485 649 489Z",P.peach)+
         [521,574,621,667].map((k,i)=>e(k,[412,380,374,391][i],6,10,h?P.wine:P.apricot)).join("");break;
    case "pets":
      content=e(600,532,168,43,P.berry)+e(600,510,159,36,P.blush)+
        tr(600,434,1.45,p("M-58 -12L-54 -72L-17 -47H17L55 -73L59 -11Q59 66 0 69Q-60 68 -58 -12Z",P.wood)+eyes(h));break;
    case "playhouse":
      content=rect(387,448,426,107,P.sand,26)+p("M514 468H689L664 555H540Z",P.rose)+
        p("M600 469V338M600 419Q558 387 534 409M600 401Q636 370 671 386","none",P.leaf,12)+
        (h?e(599,327,43,43,P.berry)+e(598,326,19,19,P.gold):e(600,335,19,25,P.sage));break;
    case "gallery":
      content=rect(409,265,382,293,P.wood,16)+rect(429,287,342,252,P.paper,10)+tr(600,403,.86,bust(P.peach,"#735345",P.berry,h))+ (h?sparkle(740,311,1.2,P.gold):"");break;
    case "runway":
      b+=p("M261 142H939V178H261Z",P.darkwood)+p("M280 178H445Q426 337 280 425ZM920 178H755Q774 337 920 425Z",P.wine)+
        p("M553 364H647L832 606H368Z",P.berry)+p("M585 383H615L720 604H480Z",P.rose);
      content=(h?'<g class="catwalk">':"<g>")+tr(h?678:600,h?468:398,h?1.29:1.13,bust(P.peach,"#735345",[P.berry,P.sky,P.sage][s.look],h))+"</g>"+
        (s.step===1?e(600,570,63,12,P.gold):"");break;
    default:
      b+=arc(439,181,322,380,P.wood)+arc(460,204,280,336,P.ice)+p("M464 453L713 210L739 260L476 537Z",P.paper);
      content=tr(600,407,1.15,bust(P.peach,"#735345",P.berry,h))+
        (h?tr(600,429,1,p("M-11 0Q0 10 11 0","none",P.wine,5)):"");break;
  }
  b+=area(A.destination(s)??"stage",A.names[A.target(s)]??"Use the marked surface",348,226,493,364,content,!!a);
  if(h)b+=sparkle(770,299,1.28,P.gold)+sparkle(443,322,.82,P.gold)+finish(s);
  else b+=token(s,194,371)+tray(s);
  return b+top(s);
}
function room(s){
  const h=s.phase==="delight",i=s.index,need=A.goal(s)[s.step],c=s.chapter;
  let b="",content="",targetLabel="", r=[480,269,240,167];
  if(c==="fair"){
    b=trim("#E3E8F8","#C4C7E6")+windowArt(879,57,.92)+
      p("M270 532Q324 257 589 189Q853 236 925 532Z","#F6DEE6",P.wine,6)+
      p("M310 526Q370 289 589 230Q806 274 883 526Z","#FDF2CC")+
      e(605,578,297,49,P.blush)+p("M340 545H858V593H340Z",P.wood)+e(599,546,259,35,P.sand);
    const n=A.goal(s)[0];
    content=tr(n==="tea"?550:(n==="swing"&&h?796:600),n==="swing"&&h?402:414,n==="swing"&&h?.65:1.34,fairy(i,h));
    if(n==="tea"){
      content+=rect(675,499,111,51,P.wood,8)+e(730,500,74,17,P.darkwood)+pic("tea",730,477,.84)+(h?e(728,466,24,7,P.darkwood):"");
      r=[650,414,169,143];targetLabel="Tea table";
    } else if(n==="swing"){
      content+=p("M711 548L745 290H849L887 548","none",P.darkwood,11)+p("M756 291V492M838 291V492","none",P.wood,7)+rect(739,481,116,22,P.wood,8);
      r=[719,328,150,221];targetLabel="Swing seat";
    } else if(n==="brush"){r=[438,292,328,235];targetLabel="Visitor wings";if(h)content+=sparkle(500,399,.65,P.ochre)+sparkle(702,399,.65,P.ochre);}
    else {r=[448,281,304,230];targetLabel="Fairy visitor";if(h)content+=pic("bubble",774,397,1.25);}
    if(h)content+=sparkle(732,301,1.2,P.gold)+sparkle(488,313,.9,P.gold);
  }else if(c==="salon"){
    b=trim(P.blush,P.wood)+windowArt(865,57,.92)+arc(416,66,368,424,P.darkwood)+
      arc(434,84,332,387,P.ice,P.berry,10)+p("M448 375L723 126L761 187L455 449Z",P.paper)+
      rect(302,485,595,44,P.darkwood,15)+rect(326,530,547,32,P.wood,9)+e(600,583,192,34,P.oat);
    content=rect(499,483,201,51,P.wine,20)+rect(563,525,73,66,P.darkwood,10)+
      tr(600,384,1.30,bust([P.peach,"#8D573F","#B37654"][i],["#A77C5D","#543A35","#BD885B"][i],P.berry,h))+
      (A.goal(s).slice(0,s.step).includes("clip")?pic("clip",650,329,.50):"")+
      (h?sparkle(731,329,1.15,P.gold):"");
    const steps=A.goal(s).slice(0,s.step);
    if(steps.includes("comb"))content+=p("M546 353Q565 301 614 310","none",P.wood,8);
    if(steps.includes("shower"))content+=pic("bubble",680,297,.54);
    targetLabel="Client hair";
  }else{
    b=trim(P.ice,"#D7B891")+windowArt(868,63,.91)+rect(284,550,644,33,P.sand,13)+e(602,600,306,42,P.oat);
    const done=A.goal(s).slice(0,s.step);
    content=e(609,535,289,76,P.blue)+e(609,530,277,61,P.ice)+
      tr(515,440,1.04,bust([P.peach,"#9D593D","#C78866"][i],["#795242","#413746","#694A3B"][i],P.sky,h))+
      p("M322 541H896Q865 655 815 655H407Q353 651 322 541Z",P.paper,P.wood,5)+
      p("M335 553Q609 593 883 553","none",P.sky,8)+
      e(430,660,17,16,P.darkwood)+e(785,660,17,16,P.darkwood)+
      p("M816 490V440Q816 416 844 416Q871 416 871 442","none",P.darkwood,13)+
      (done.includes("duck")?pic("duck",727,514,.94):"")+
      (done.includes("cucumber")?pic("cucumber",515,434,.61):"")+
      (done.includes("sponge")?pic("bubble",638,497,1.03):"")+
      (done.includes("towel")?pic("towel",512,508,1.06):"");
    if(need==="cucumber"){r=[440,385,153,111];targetLabel="Visitor eyes";}
    else if(need==="towel"){r=[417,470,195,118];targetLabel="Visitor shoulders";}
    else{r=[383,480,451,92];targetLabel="Bath water";}
  }
  // Fixture has physical support and follows the same spatial rules across visitors.
  b+=rect(147,379,182,198,P.wood,17)+rect(138,367,199,20,P.darkwood,6)+
      rect(164,411,145,123,P.sand,12)+e(236,467,20,21,P.wood);
  if(!h)b+=token(s,167,265);
  if(h)b+=content;
  else {
    // One transparent reachable destination overlays the illustration; painted art never intercepts taps.
    b+='<g aria-hidden="true">'+content+'</g>';
    if(s.armed)b+=e(r[0]+r[2]/2,r[1]+r[3]/2,r[2]*.42,r[3]*.41,"none",P.ochre,5);
    b+=area(A.destination(s),targetLabel,...r,"",!!s.armed);
  }
  if(h)b+=sparkle(765,343,1.3,P.gold)+sparkle(422,339,.85,P.gold)+finish(s);
  else b+=tray(s);
  return b+top(s);
}
function svg(s){
  const defs='<defs><linearGradient id="sun"><stop stop-color="#FCE8D2"/><stop offset="1" stop-color="#FDF8EE"/></linearGradient></defs>';
  const b=s.chapter==="dress"?(s.door?secondary(s):hall(s)):room(s);
  return '<svg viewBox="0 0 1200 780" xmlns="http://www.w3.org/2000/svg" role="group" aria-label="'+heading(s)+'">'+defs+b+'</svg>';
}
const qs=new URLSearchParams(location.search);
const chapter=qs.get("chapter")??"dress";
function stepBy(s,mode){
  for(let i=0;i<(mode==="delight"?A.goal(s).length:Math.max(0,A.goal(s).length-1));i++){
    s=A.advance(s,{type:"tool",id:A.goal(s)[s.step]});
    s=A.advance(s,{type:"apply",id:A.destination(s)});
  }
  if(mode==="act")s=A.advance(s,{type:"tool",id:A.goal(s)[s.step]});
  return s;
}
function initial(ch,door){let s=A.begin(ch);return door?A.advance(s,{type:"open",id:door}):s;}
const summaries={
  dress:["The wardrobe is a room","Six activity pictures sit on things in the room, so no menu detour. A bottle and cushion replace the hand-sign tile.","Choose a look, walk the carpet, then go back or walk again. Cut scoring, rivals and voting in this proposal."],
  fair:["One guest, one wish","The compact is a door into an entire room. The visitor and matching pictogram are visible on arrival.","Give tea, offer a swing, paint wings, or blow bubbles. Next rotates visitors only after a celebration."],
  salon:["A style for this client","The card sits on the vanity. Tools are on the counter, never an overlay on the client’s face.","First comb, then clip for Ari. Mina wants rinse then comb; Jo wants a clip. A wrong tool changes nothing."],
  spa:["A bath with a reason","Read the guest’s request from the shelf. Match the picture and use the bath, eyes or shoulders.","Duck, cucumbers, or a two-step sponge and towel goal. The existing bath stays available in the release design."]
};
function still(ch){
  if(ch==="dress"){
    const n=initial(ch,"nails"),r=initial(ch,"runway");
    return [["Arrival • six routes in view",initial(ch)],["Need • bottle and cushion",n],
      ["Act • choose a look, then walk the carpet",stepBy(r,"act")],["Delight • pose, then replay or return",stepBy(r,"delight")]];
  }
  const s=initial(ch),done=stepBy(s,"delight");
  return [["Arrival + need • request already visible",s],["Act • match, then use on the scene",stepBy(s,"act")],
    ["Delight • the completed action stays visible",done],["Next • a new visitor and visible wish",A.advance(done,{type:"next"})]];
}
function sheet(ch){
  const [title,description,detail]=summaries[ch];
  return '<article class="sheet" data-sheet="'+ch+'"><header><p class="label">GLIMMIE · UX LANE A / PROTOTYPE</p><h1>'+title+'</h1><p>'+description+'</p></header>'+
    '<div class="frames">'+still(ch).map(([label,s],i)=>'<figure><figcaption><b>0'+(i+1)+'</b> '+label+'</figcaption>'+svg(s)+'</figure>').join("")+'</div>'+
    '<footer>'+detail+' <span>Adult annotation only. No text is shown during play.</span></footer></article>';
}
const chs=["dress","fair","salon","spa"];
if(qs.has("sheet")||qs.has("storyboard")){
  holder.innerHTML=qs.has("sheet")?sheet(chs.includes(chapter)?chapter:"dress"):chs.map(sheet).join("");
  document.body.classList.add("proof"); return;
}
let state=initial(chapter,qs.get("door"));
function render(focus=""){
  holder.innerHTML=svg(state);
  holder.dataset.chapter=state.chapter;
  holder.dataset.phase=state.phase;
  holder.dataset.step=state.step;
  holder.dataset.visitor=state.index;
  frameViewport();
  if(focus){
    [...holder.querySelectorAll("[data-event]")].find(x=>x.dataset.event+":"+x.dataset.id===focus)?.focus();
  }
}
function fire(el,key=false){
  if(!el)return;
  const {event:type,id}=el.dataset;
  const old=state;
  state=A.advance(state,{type,id});
  let f=type+":"+id;
  if(key){
    if(state.phase==="delight")f="next:next";
    else if(type==="tool"&&state.armed)f="apply:"+A.destination(state);
    else if(type==="next"&&old.chapter==="dress")f="open:"+old.door;
    else if(type==="next"||type==="open"||type==="apply")f="tool:"+A.goal(state)[state.step];
    else if(type==="back")f=old.door?"open:"+old.door:"tool:"+A.goal(state)[state.step];
  }
  render(key?f:"");
}
function frameViewport(){
  const stage=holder.firstElementChild, ratio=holder.clientWidth/Math.max(holder.clientHeight,1);
  if(!stage||ratio<1.2)return;
  const w=780*ratio;
  stage.setAttribute("viewBox", (600-w/2)+" 0 "+w+" 780");
}
window.addEventListener("resize",frameViewport);
holder.addEventListener("click", ev=>fire(ev.target.closest("[data-event]")));
holder.addEventListener("keydown",ev=>{if(ev.key===" "||ev.key==="Enter"){ev.preventDefault();fire(ev.target.closest("[data-event]"),true);}});
render();
})();
