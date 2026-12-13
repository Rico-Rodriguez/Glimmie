import {Application,Assets,Container,Sprite,Texture} from 'pixi.js';
import {ailments,complete,next,target,type Visit,type Spot} from './vet-model';

export type Point={x:number;y:number};
export type Meta={
  anchors:Record<string,[number,number]>;
  items:Record<string,{repo:number[];eye:number[];mouth:number[];face:{ink:string};tip?:number[];tint?:string}>;
};
export const base='/room/pet-vet/';
export const asset=(id:string)=>base+id+'.webp';
export function artName(s:Spot,i:number){
  if(s.kind==='mud'&&s.stage===1)return 'bubbles';
  if(s.kind==='scrape'&&s.stage===1)return 'scrapeClean';
  if(s.kind==='fleas')return ['bug','bugGreen','bugPink'][i%3];
  if(s.kind==='leaves')return ['leaf','leafGold','leafRed'][i%3];
  if(s.kind==='cold')return s.wipe>=1?'rednose':'drip';
  return ailments[s.kind].icon;
}

export async function makeStage(meta:Meta,bowBandage=false){
  const app=new Application();
  await app.init({width:600,height:660,resolution:Math.min(2,devicePixelRatio),preference:'webgl',
    antialias:true,backgroundAlpha:0,autoStart:false});
  const reduced=matchMedia('(prefers-reduced-motion: reduce)');
  const layers=new Container();
  const face=new Container(),body=new Container(),spots=new Container(),wear=new Container(),fx=new Container();
  app.stage.addChild(layers);
  layers.addChild(body,spots,face,wear,fx);
  const faceTop=new Container(),stream=new Container();
  layers.addChildAt(faceTop,layers.getChildIndex(wear));layers.addChild(stream);
  let motions:Array<(time:number)=>void>=[];
  let nozzle:Point|undefined;
  function rinse(t:number){
    stream.visible=!!nozzle;
    if(!nozzle)return;
    if(!stream.children.length)for(let i=0;i<16;i++)prop(stream,'drip',0,0,.19);
    for(const [i,drop] of stream.children.entries()){
      const travel=(t*1.75+(i%4)/4+Math.floor(i/4)*.09)%1;
      drop.x=nozzle.x+(Math.floor(i/4)-1.5)*(16+travel*38);
      drop.y=nozzle.y+travel*210;
    }
  }
  const textures=new Map<string,Texture>();
  let dead=false,animal='',visit:Visit,blink=false,emotion='',until=0,frame=0,look=0;
  let prior='',lastPaint=0;
  let motes:{s:Sprite;start:number;vx:number;vy:number;x:number;y:number}[]=[];
  function sprite(parent:Container,id:string,x:number,y:number,w:number,h:number,angle=0){
    const s=new Sprite(textures.get(id));
    s.anchor.set(.5);s.position.set(x,y);s.width=w;s.height=h;s.angle=angle;
    parent.addChild(s);return s;
  }
  function clear(g:Container){for(const child of g.removeChildren())child.destroy();}
  function prop(parent:Container,id:string,x:number,y:number,k=1,rotation=0){
    const [px,py,w,h]=meta.items['prop:'+id].repo;
    return sprite(parent,'prop-'+id,x+(px+w/2)*k,y+(py+h/2)*k,w*k,h*k,rotation);
  }
  // Source textures are URL-addressed and shared across each patient's poses,
  // not flattened into a separate full-screen texture for each frame.
  const files=Object.keys(meta.items).filter(k=>k.startsWith('prop:')||k.startsWith('code:'))
    .map(k=>k.replace(':','-'));
  files.push(...files.filter(f=>f.startsWith('code-eyes_')).map(f=>f.replace('code-','reverse-')));
  async function preload(keys:string[]){
    await Promise.all(keys.map(async k=>{if(!textures.has(k))textures.set(k,await Assets.load<Texture>(asset(k==='prop-bandage'&&bowBandage?'owned-'+k:k)));}));
  }
  await preload(files);
  function drawFace(){
    const a=meta.items['patient:'+animal], ill=visit.spots.some(s=>next(s)&&['cold','tummy'].includes(s.kind));
    let eyes=complete(visit)?'happy':ill?'tired':'sad',mouth=complete(visit)?'smile':ill?'wavy':'frown';
    if(emotion==='yum'){eyes='happy';mouth='yum';}
    if(emotion==='giggle'){eyes='happy';mouth='wide';}
    if(emotion==='ouch'){eyes='wince';mouth='ouch';}
    if(emotion==='wow'){eyes='sparkle';mouth='o';}
    if(emotion==='healed'){eyes='sparkle';mouth='grin';}
    if(blink)eyes='blink';
    const signature=animal+eyes+mouth+look;
    if(signature===prior)return;
    prior=signature;clear(face);
    const k=(600-2*a.eye[0])/124;
    const reverse=a.face.ink==='#FDF8EE';
    sprite(face,(reverse?'reverse-':'code-')+'eyes_'+eyes,300+look,a.eye[1]-2*k,248*k,120*k);
    sprite(face,'code-mouth_'+mouth,a.mouth[0],a.mouth[1],80,50);
  }
  // Keep each effect in its native anchor space. Shrink or displace solid
  // marks as treatment advances rather than alpha-mixing two skin textures.
  function drawSymptoms(){
    clear(spots);clear(faceTop);motions=[];
    visit.spots.forEach((s,i)=>{
      const [x,y]=meta.anchors[s.anchor],p=s.progress;
      const phase=i*1.7;
      if(!next(s)){
        if(s.kind==='scrape')prop(spots,'bandage',x,y,.68,i*37%50-25);
        if(s.kind==='sprain')prop(spots,'cast',x,y,.88,x<300?-10:10);
        return;
      }
      const k=s.kind;
      if(k==='mud'){
        if(!s.stage)prop(spots,'mud',x,y,.85*(1-.64*p));
        const amount=s.stage?1-p:p*.9;
        if(amount>.02){
          const suds=prop(spots,'bubbles',x,y+(s.stage?p*30:0),.28+.65*amount);
          motions.push(t=>{suds.angle=Math.sin(t*5+phase)*4;});
        }
      }else if(k==='scrape'){
        prop(spots,'scrapeClean',x,y,.8);
        if(!s.stage)prop(spots,'scrape',x,y,.8*(1-p*.85));
      }else if(k==='toothache'){
        prop(spots,'swelling',x,y,s.stage?.45:.8-p*.25);
        const [mx,my]=meta.items['patient:'+animal].mouth;
        if(s.stage&&p>.05)prop(faceTop,'bubbles',mx+30,my+12,.3+p*.35);
      }else if(k==='cold'){
        prop(faceTop,'rednose',x,y,.9);
        if(s.wipe<1){
          const drop=prop(faceTop,'drip',x+16,y+24,.7*(1-.7*(s.stage===2?p:s.wipe))),baseY=drop.y;
          motions.push(t=>{drop.y=baseY+Math.sin(t*2.2)*4;});
        }
        prop(faceTop,'chill',300,meta.items['patient:'+animal].eye[1],.92);
      }else if(k==='rash')prop(spots,'rash',x,y,.75*(1-.8*p));
      else if(k==='thorns')prop(spots,'thorn',x,y-6,.75,x<300?-22:22);
      else if(k==='sprain'){
        const bump=prop(spots,'bump',x,y,s.stage?.5:.8-p*.25),initial=bump.scale.x;
        motions.push(t=>{bump.scale.set(initial*(1+.05*Math.sin(t*6)));});
      }else if(k==='tummy'){
        const swirl=prop(spots,'swirl',x,y,s.stage?.55:.85);
        motions.push(t=>{swirl.angle=t*90;});
      }else{
        const bug=k==='fleas',leaf=prop(spots,artName(s,i),x,y,bug?.58:.8),baseY=leaf.y;
        motions.push(t=>{leaf.angle=(bug?10:8)*Math.sin(t*(bug?3:2)+phase);
          if(bug)leaf.y=baseY-Math.abs(Math.sin(t*5+i))*10;});
      }
    });
  }
  function paint(){
    if(dead||!animal)return;
    drawFace();app.render();
  }
  function tick(now:number){
    if(dead)return;
    frame=requestAnimationFrame(tick);
    if(document.hidden||!app.canvas.isConnected||!animal||now-lastPaint<33)return;
    lastPaint=now;
    if(now>=until){emotion='';layers.scale.y=1;layers.y=0;}
    let refresh=!!emotion||!!motes.length;
    if(!reduced.matches){
      if(nozzle||motions.length){
        for(const action of motions)action(now/1000);
        rinse(now/1000);refresh=true;
      }
      const closing=now%4050<130;
      if(closing!==blink){blink=closing;refresh=true;}
      if(emotion){
        const k=Math.max(0,Math.min(1,(until-now)/430));
        layers.scale.y=1+Math.sin(k*Math.PI)*.025;layers.y=640*(1-layers.scale.y);
      }
      for(const m of motes){
        const t=(now-m.start)/950;
        m.s.x=m.x+m.vx*t;m.s.y=m.y+m.vy*t+170*t*t;m.s.angle=t*120;
        if(t>=1)m.s.destroy();
      }
      motes=motes.filter(m=>!m.s.destroyed);
    }
    if(refresh||until>0&&now>=until){if(now>=until)until=0;paint();}
  }
  frame=requestAnimationFrame(tick);
  app.canvas.addEventListener('webglcontextrestored',paint);
  return {
    canvas:app.canvas,
    async show(id:string,v:Visit){
      const key='patient-'+id+'-p';
      await preload([key]);
      if(dead)return;
      if(id!==animal){
        if(animal){const old='patient-'+animal+'-p';textures.delete(old);void Assets.unload(asset(old));}
        clear(body);clear(fx);motes=[];emotion='';look=0;
        sprite(body,key,300,330,600,660);
      }
      visit=v;animal=id;prior='';clear(wear);drawSymptoms();
      for(const s of v.stickers)prop(wear,s.prop,s.x,s.y,.93,s.rotation);
      paint();
    },
    refresh(){drawSymptoms();paint();},
    water(p?:Point){nozzle=p;rinse(0);paint();},
    lookAt(x:number){if(reduced.matches)return;look=Math.round(Math.max(-5,Math.min(5,(x-300)/45)));paint();},
    react(pose:string,p:Point,propId?:string,tool?:string){
      emotion=pose;until=performance.now()+820;
      if(!reduced.matches){
        for(let i=0;i<6;i++){
          const water=tool==='shower'||tool==='spray';
          const bubbles=['toothbrush','sponge','swab','cream'].includes(tool??'');
          const falling=water||tool==='icepack';
          const decoration=i===0&&propId?propId:water?'drip':bubbles?'bubbles':
            tool==='icepack'?'chill':null;
          const s=decoration?prop(fx,decoration,p.x,p.y,i===0?.8:.38):sprite(fx,tool==='stethoscope'||i%2?'code-heart':'code-sparkle',p.x,p.y,35,35);
          motes.push({s,x:p.x+(falling?(i-2.5)*15:0),y:p.y-(falling?102+i*5:0),start:performance.now(),
            vx:(i-2.5)*(falling?9:45),vy:falling?25:-200-Math.random()*95});
        }
      }
      paint();
    },
    destroy(){
      dead=true;cancelAnimationFrame(frame);
      app.destroy({removeView:true},{children:true});
    }
  };
}
