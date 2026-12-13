import type {RealApi} from '../api';
import {atelier,local,oval,paint,sprite,stroke,symbol,limit,uid,validPt,within,type Button,type Brush,type Pt} from '../atelier';

type Line={ink:string;p:Pt[];w:number};
type Look={wear:Record<string,string>;colors:Record<string,string>;bg:string;face:Line[];nails:Line[][];pet:string;petAcc:string;stickers:[string,number,number][]};
const discoveries=['runwayStar','outfitSet','petBestie','nailArtist','glamMakeup','colorAlchemist','storyDirector','photoQueen'];
const rooms:Record<string,string>={closet:'👗',makeup:'💄',nails:'💅',pets:'🐾',playhouse:'🎪',runway:'🏆',photo:'📷',gallery:'🖼️'};
const categories:Record<string,string>={dress:'👗',top:'👚',bottom:'👖',outer:'🧥',socks:'🧦',shoes:'👟',hat:'👑',hairBack:'👩',hairFront:'💇',face:'👧',brows:'〰️',eyes:'👁️',nose:'👃',mouth:'👄',cheeks:'☺️',makeup:'🌸',earrings:'💎',neck:'📿',glasses:'👓',back:'🦋',hold:'🧸',background:'🏞️',sets:'🎁'};
const palette=['#ee6980','#feae43','#ffe895','#71d6af','#77b7ee','#b79be9','#713f39','#f8c69e','#8e5841','#fff7e4'];
const fresh=():Look=>({wear:{hairBack:'hb_twintails',hairFront:'hf_wispy',face:'face_round',eyes:'e_sparkle',mouth:'m_grin',nose:'n_button',cheeks:'b_rosy',brows:'br_soft',dress:'d_princess',shoes:'sh_maryjane',hat:'h_crown'},colors:{},bg:'bg_bedroom',face:[],nails:Array.from({length:5},()=>[]),pet:'kitty',petAcc:'',stickers:[]});
const stageDefaults=()=>({stageX:450,stageY:548,mode:'balloon',frozen:false,guest:'bunny'});
const initial=()=>({stage:stageDefaults(),look:fresh(),gallery:[] as {id:string;look:Look;stage:boolean}[],finds:[] as string[],paid:[] as string[],theme:0,room:'closet',affection:0});
const inkOK=(s:any)=>typeof s==='string'&&/^#[0-9a-f]{6}$/i.test(s);
function goodLines(a:any){return Array.isArray(a)&&a.length<=512&&a.every(v=>inkOK(v?.ink)&&v.w>0&&v.w<=60&&Array.isArray(v.p)&&v.p.length<=1024&&v.p.every(validPt))}
function goodLook(x:any){
 return x&&typeof x.bg==='string'&&/^bg_[a-z]+$/.test(x.bg)&&typeof x.pet==='string'&&typeof x.petAcc==='string'&&x.wear&&x.colors&&Object.keys(x.wear).every(k=>Object.hasOwn(categories,k)&&typeof x.wear[k]==='string')&&Object.values(x.colors).every(inkOK)&&goodLines(x.face)&&Array.isArray(x.nails)&&x.nails.length===5&&x.nails.every(goodLines)&&Array.isArray(x.stickers)&&x.stickers.every((s:any)=>Array.isArray(s)&&typeof s[0]==='string'&&validPt(s.slice(1)))
}
export function valid(data:unknown):boolean{
 const d=data as any;
 return !!(goodLook(d?.look)&&(!d.stage||Number.isFinite(d.stage.stageX)&&Number.isFinite(d.stage.stageY)&&typeof d.stage.guest==='string'&&typeof d.stage.frozen==='boolean'&&['balloon','xylophone','tea'].includes(d.stage.mode))&&Object.hasOwn(rooms,d.room)&&Number.isInteger(d.theme)&&d.theme>=0&&d.theme<3&&Number.isFinite(d.affection)&&Array.isArray(d.gallery)&&d.gallery.every((a:any)=>typeof a?.id==='string'&&goodLook(a.look)&&typeof a.stage==='boolean')&&Array.isArray(d.paid)&&d.paid.every((a:any)=>typeof a==='string')&&Array.isArray(d.finds)&&d.finds.every((f:string)=>discoveries.includes(f)));
}
export async function mount(root:HTMLElement,api:RealApi){
 const bgs='bedroom park beach castle night candy garden sea stage snow rainbow dots space sunset forest bakery'.split(' ').map(v=>'@bg_'+v);
 const {c,canvas,data,play,menu,save,burst,plate,photo,host}=await atelier(root,api,'dress-up',['dressup','fairies',...bgs]);
 const d=data.dressup,items=d.items;
 let s:ReturnType<typeof initial>=api.read()??initial(),cat='dress',color=palette[0],mix=false,tool='brush',page=0,mark='🌟',run=0,score=0;
 let drawing:Line|null=null,nail=-1,drag=-1,history:Look[]=[],lastPet=0,ball:Pt=[700,325],vy=0,feed='🍎';
 let {stageX,stageY,mode,frozen,guest}=s.stage??stageDefaults();
 const now=()=>performance.now()/1000;
 function find(k:string){if(!s.finds.includes(k)){s.finds.push(k);burst(480,250,'⭐')}}
 function remember(){history.push(structuredClone(s.look));if(history.length>40)history.shift()}
 function undo(){if(history.length){s.look=history.pop()!;api.sound('flip');commit()}}
 const allowed=(k:string)=>!['h_moonband','p_fairyWand','h_hanbokCrown'].includes(k)||api.owns('dressup/'+k);
 const options=(k:string)=>Object.keys(items).filter(v=>items[v].category===k&&allowed(v));
 function commit(reward=0){s.stage={stageX,stageY,mode,frozen,guest};void save(s,reward);controls()}
 function change(k:string,v:string){
   const l=s.look;
   if(k==='dress'){delete l.wear.top;delete l.wear.bottom}
   if(k==='top'||k==='bottom'){delete l.wear.dress;l.wear.top??='t_tee';l.wear.bottom??='b_skirt'}
   if(k==='background')l.bg=v;
   else l.wear[k]=v;
 }
 function equip(k:string,v:string){
   remember();change(k,v);api.sound('b_clink');burst(560,455);commit()
 }
 function surprise(){
   remember();
   for(const k of ['hairBack','hairFront','dress','shoes','hat','hold','eyes','mouth']){
     const a=options(k);change(k,a[Math.floor(Math.random()*a.length)])
   }
   api.sound('sparkle');burst();commit()
 }
 function dress(g:Brush,l:Look,t:number){
   const put=(key:string,v=l.wear[key])=>{
     const item=items[v];if(!item||!allowed(v))return;
     paint(g,item.parts,l.colors[key],key==='hairBack'?'hairSplitFront':'');
   };
   put('back');put('hairBack');
   paint(g,d.body.filter((p:any)=>!p.role.startsWith('under')&&p.role!=='grip'),l.colors.face);
   for(const k of ['socks','shoes','bottom','top','dress','outer','neck','face','cheeks','nose'])put(k);
   put('eyes',t%4.7<.14?'eyes_closed':l.wear.eyes);put('mouth');put('makeup');
   g.save();g.beginPath();g.ellipse(512,385,169,145,0,0,7);g.clip();
   for(const line of l.face)stroke(g,line.p,line.ink,line.w);g.restore();
   for(const k of ['glasses','hairFront','earrings','brows','hat','hold'])put(k);
 }
 function animal(g:Brush,l:Look,x:number,y:number,w:number){
   const pet=d.pets[l.pet];if(!pet)return;
   sprite(g,pet,x,y,w);
   if(l.petAcc)symbol(g,l.petAcc,x,y-w*.34,w*.32)
 }
 const nails:Pt[]=[[255,438],[386,258],[512,212],[638,258],[763,351]];
 function hand(l:Look){
   const skin=l.colors.face||'#f8c69e';
   oval(c,512,651,246,205,skin,'#d09773');
   for(const [i,[x,y]] of nails.entries()){
     for(const [w,tint] of [[118,'#d09773'],[110,skin]] as const)stroke(c,[[x,y],[x+(512-x)*.32,610]],tint,w);
     oval(c,x,y+8,44,60,'#fff0df','#db907f');
     c.save();c.clip();
     for(const ln of l.nails[i])stroke(c,ln.p,ln.ink,ln.w);c.restore();
     if(l.nails[i].length)oval(c,x-19,y-20,6,14,'#fff6d9');
   }
 }
 const themes=[['👑','d_princess','h_crown','p_wand'],['🩰','d_ballerina','sh_ballet','h_bigbow'],['🧙','d_witchy','h_witch','w_bat']];
 function walk(){
   if(run>now())return;
   const ids=Object.values(s.look.wear),theme=themes[s.theme];
   const matches=theme.slice(1).filter(k=>ids.includes(k)).length;
   score=Math.min(3,1+matches+Number(!!matches&&!!(s.look.face.length||s.look.nails.some(a=>a.length))));
   const key='run:'+s.theme+JSON.stringify(s.look.wear),paid=s.paid.includes(key);
   if(!paid)s.paid.push(key);
   run=now()+3;find('runwayStar');api.sound('fanfare');burst();s.theme=(s.theme+1)%themes.length;commit(paid?0:score+2)
 }
 function snap(){
   const stage=s.room==='playhouse',look=structuredClone(s.look);
   if(stage){look.pet=guest;look.bg='bg_stage';find('storyDirector')}
   if(s.room==='photo')find('photoQueen');
   const k=JSON.stringify(look),exists=s.gallery.some(a=>a.stage===stage&&JSON.stringify(a.look)===k);
   if(!exists)s.gallery.push({look,id:uid(),stage});
   api.sound('b_cap');burst(512,360,'💗');page=Math.max(0,s.gallery.length-4);
   commit(exists?0:stage?3:2);
 }
 function select(room:string){
   s.room=room;mix=false;drawing=null;drag=-1;tool='brush';score=0;
   api.sound('flip');commit();host.querySelector('.at-items')!.scrollLeft=0;
 }
 function swatches():Button[]{return palette.map(v=>[v,g=>oval(g,60,60,48,48,v,'#e4ab88'),()=>{
   if(mix){
     const blend=(a:string,b:string)=>Math.round(Math.sqrt((parseInt(a,16)**2+parseInt(b,16)**2)/2)).toString(16).padStart(2,'0');
     color='#'+[1,3,5].map(n=>blend(color.slice(n,n+2),v.slice(n,n+2))).join('');
     find('colorAlchemist')
   }else color=v;
   if(s.room==='closet'&&!['sets','background'].includes(cat)){remember();s.look.colors[cat]=color}
   api.sound('b_dip');commit()
 },color===v])}
 function controls(){
   const l=s.look;
   const nav:Button[]=[['Undo','↶',undo],['Surprise','🎲',surprise],['Save picture','📸',snap]];
   const tools:Button[]=Object.entries(rooms).map(([k,i])=>[k,i,()=>select(k),s.room===k]);
   const a:Button[]=[];
   const pick=(name:string,icon:string)=>a.push([name,icon,()=>{tool=name;api.sound('b_brush');controls()},tool===name]);
   const mixer:Button=['Mix colours',g=>{oval(g,60,60,53,53,color);symbol(g,'🎨',60,61,64)},()=>{mix=!mix;controls()},mix];
   if(s.room==='closet'){
     const cats=Object.keys(categories),i=cats.indexOf(cat);
     const rotate=(n:number)=>{cat=cats[(i+n+cats.length)%cats.length];mix=false;controls();host.querySelector('.at-items')!.scrollLeft=0};
     nav.push(['Previous shelf','◀',()=>rotate(-1)],[cat,categories[cat],()=>rotate(1)],['Next shelf','▶',()=>rotate(1)],mixer);
     if(mix)a.push(...swatches());
     else if(cat==='background'){
       for(const bg of bgs)a.push([bg.slice(1),g=>g.drawImage(data[bg],0,15,120,90),()=>equip(cat,bg.slice(1)),l.bg===bg.slice(1)]);
     }else if(cat==='sets'){
       for(const [icon,dress,x,y] of themes)a.push([dress,icon,()=>{remember();for(const id of [dress,x,y])change(items[id].category,id);find('outfitSet');commit()}])
     }else{
       if(['hat','makeup','glasses','earrings','back','neck','hold','socks','outer'].includes(cat))a.push(['Remove','🧺',()=>{remember();delete l.wear[cat];commit()}]);
       for(const v of options(cat))a.push([v,g=>sprite(g,items[v],60,60,109,109,l.colors[cat]),()=>equip(cat,v),l.wear[cat]===v]);
     }
   }else if(s.room==='makeup'||s.room==='nails'){
     nav.push(mixer);pick('brush','🖌️');pick('glitter','✨');pick('sponge','🧽');
     a.push(...swatches())
   }else if(s.room==='pets'){
     for(const [id,o] of Object.entries(d.pets))a.push([id,g=>sprite(g,o,60,60,112),()=>{remember();l.pet=id;commit()},l.pet===id]);
     for(const v of ['🎀','👑','🌻','🧢'])nav.push([v,v,()=>{remember();l.petAcc=v;commit()},l.petAcc===v]);
     for(const v of ['🍎','🥕','🧼','🪮'])a.unshift([v,v,()=>{feed=v;controls()},v===feed])
   }else if(s.room==='runway'){
     a.push(['Walk runway','🏆',walk]);
     for(const id of themes[s.theme].slice(1))a.push([id,g=>sprite(g,items[id],60,60,104),()=>equip(items[id].category,id)]);
     if(s.gallery.length)nav.push(['Replay looks','🎞️',()=>{remember();s.look=structuredClone(s.gallery[page++%s.gallery.length].look);commit()}])
   }else if(s.room==='playhouse'){
     for(const [m,i] of [['balloon','🎈'],['xylophone','🎹'],['tea','🫖']])a.push([m,i,()=>{mode=m;commit()},mode===m]);
     a.push(['Freeze',frozen?'▶️':'❄️',()=>{frozen=!frozen;commit()},frozen]);
     for(const v of Object.keys(d.pets))a.push([v,g=>sprite(g,d.pets[v],60,60,102),()=>{guest=v;commit()},guest===v]);
   }else if(s.room==='photo'){
     for(const v of ['🌟','🌸','🎀','💗','🍭','🍒','🌈','🦋'])a.push([v,v,()=>{mark=v;controls()},mark===v]);
     nav.push(['Grown-up download','📥',photo]);
   }else{
     page=limit(page,0,Math.max(0,s.gallery.length-1));
     a.push(['Earlier','◀',()=>{page=Math.max(0,page-4);controls()}]);
     for(const p of s.gallery.slice(page,page+4))a.push(['Recall '+p.id,g=>local(g,0,0,.117,()=>dress(g,p.look,1)),()=>{remember();s.look=structuredClone(p.look);select('closet')}]);
     a.push(['Later','▶',()=>{if(page+4<s.gallery.length)page+=4;controls()}]);
   }
   menu(nav,tools,a)
 }
 function draw(t:number,dt:number){
   const l=s.look,room=s.room;
   plate(data[room==='runway'||room==='playhouse'?'@bg_stage':'@'+l.bg]||data['@bg_bedroom']);
   const bob=Math.sin(t*2)*4;
   if(room==='nails'){hand(l);return}
   if(room==='makeup'){local(c,-307,-232,1.6,()=>dress(c,l,t));return}
   if(room==='pets'){
     oval(c,512,646,243,44,'#d19a77');
     animal(c,l,512,420+bob-(lastPet>t?Math.abs(32*Math.sin(t*12)):0),498);
     symbol(c,feed,782,516,84);symbol(c,'💗'.repeat(Math.min(4,s.affection)),512,138,48);return
   }
   if(room==='playhouse'){
     local(c,stageX-235,stageY-402,.46,()=>dress(c,l,frozen?1:t));
     animal(c,{...l,pet:guest},680,495+(frozen?0:bob),235);
     if(mode==='balloon'){
       if(!frozen){vy+=dt*365;ball[1]+=dt*vy;if(ball[1]>590){vy=-178;ball[1]=590}}
       symbol(c,'🎈',...ball,107)
     }else if(mode==='tea'){symbol(c,'🫖',508,578,95);symbol(c,'🍰',656,579,77)}
     else for(let i=0;i<4;i++)stroke(c,[[326+120*i,610],[326+120*i,666-9*i]],palette[i],87);
     return
   }
   const moving=room==='runway'&&run>t;
   const x=moving?512+Math.sin((run-t)*2.095)*192:512;
   oval(c,x,691,166,29,'#ca9069');
   local(c,x,691+bob,.70,()=>{c.translate(-512,-876);dress(c,l,t)},moving?.072*Math.sin(t*10):0);
   animal(c,l,x+244,609+bob,178);

   if(pin)sprite(c,data.fairies.items[pin],257,356+12*Math.sin(t*2),157);
   if(room==='runway')symbol(c,score?'⭐'.repeat(score):themes[s.theme][0],243,276,56);
   for(const [icon,a,b] of l.stickers)symbol(c,icon,a,b,72);
   if(room==='gallery'&&!s.gallery.length)symbol(c,'📸',230,407,94);
 }
 function touch(k:string,x:number,y:number){
   const l=s.look,room=s.room;
   if(k==='cancel'){if(drawing||drag>=0)undo();drawing=null;drag=-1;return}
   if(room==='makeup'||room==='nails'){
     const face=room==='makeup';
     if(face){x=(x+307)/1.6;y=(y+232)/1.6}
     if(k==='start'){
       nail=nails.findIndex(([a,b])=>within(x,y,a,b,81));
       if(face?!within(x,y,512,385,178):nail<0)return;
       const lines=face?l.face:l.nails[nail];
       remember();
       if(tool==='sponge'){
         for(let i=lines.length-1;i>=0;i--)if(lines[i].p.some(([a,b])=>within(x,y,a,b,52)))lines.splice(i,1);
         api.sound('b_wipe');commit();return
       }
       if(lines.length>=512)return;
       drawing={ink:color,w:tool==='glitter'?9:face?17:48,p:[]};lines.push(drawing);
       api.sound(face?'b_lipstick':'b_polish')
     }
     if(drawing){
       if(drawing.p.length<1024)drawing.p.push([x,y]);
       if(k==='end'){drawing=null;find(face?'glamMakeup':'nailArtist');api.sound('b_dry');commit()}
     }
   }else if(room==='photo'){
     if(k==='start'){
       remember();drag=l.stickers.reduce((best,[,a,b],i)=>within(x,y,a,b,42)?i:best,-1);
       if(drag<0){drag=l.stickers.length;l.stickers.push([mark,x,y])}
     }
     if(drag>=0){l.stickers[drag]=[l.stickers[drag][0],x,y];if(k==='end'){drag=-1;api.sound('pop');commit()}}
   }else if(room==='pets'&&k==='end'&&within(x,y,512,417,283)){
     s.affection++;if(s.affection>=3)find('petBestie');
     burst(x,y,feed);lastPet=now()+.85;api.sound('b_tinkle');commit()
   }else if(room==='playhouse'){
     if(k==='start'){
       if(mode==='balloon'&&within(x,y,...ball,99)){vy=-357;api.sound('boing');burst(x,y)}
       else if(mode==='tea'&&y>470){api.sound('b_clink');burst(677,437,'💗')}
       else if(mode==='xylophone'&&y>531){api.sound('note'+limit(Math.round((x-206)/120),1,4));burst(x,y,'🎵')}
       else if(within(x,y,stageX,stageY-205,231))drag=1
     }
     if(drag===1){stageX=limit(x,175,849);stageY=limit(y+182,440,631);if(k==='end'){drag=-1;commit()}}
   }else if(room==='runway'&&k==='end')walk();
   else if(k==='end'){burst(x,y,'🌸');api.sound('tap')}
 }
 const pin=api.readRoom('fairies')?.pin;
 controls();
 return play(draw,touch,()=>{s=api.read()??initial();({stageX,stageY,mode,frozen,guest}=s.stage??stageDefaults());history=[];drag=-1;drawing=null;controls()})
}
