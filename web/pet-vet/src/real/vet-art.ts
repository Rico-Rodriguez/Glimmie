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

export async function makeStage(meta:Meta){
  const app=new Application();
  await app.init({width:600,height:660,resolution:Math.min(2,devicePixelRatio),preference:'webgl',
    antialias:true,backgroundAlpha:0,autoStart:false});
  const reduced=matchMedia('(prefers-reduced-motion: reduce)');
  const layers=new Container();
  const face=new Container(),body=new Container(),spots=new Container(),wear=new Container(),fx=new Container();
  app.stage.addChild(layers);
  layers.addChild(body,spots,face,wear,fx);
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
    await Promise.all(keys.map(async k=>{if(!textures.has(k))textures.set(k,await Assets.load<Texture>(asset(k)));}));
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
      visit=v;animal=id;prior='';clear(spots);clear(wear);
      v.spots.forEach((s,i)=>{
        const [x,y]=meta.anchors[s.anchor];
        if(!next(s)){
          // A medical dressing belongs to this visit. It cannot consume, cover
          // a slot in or evict a child's persistent custom sticker collection.
          if(s.kind==='scrape'||s.kind==='sprain')prop(spots,s.kind==='scrape'?'bandage':'cast',x,y,.9);
          return;
        }
        if(s.kind==='cold'&&s.wipe<1)prop(spots,'rednose',x,y,.8);
        prop(spots,artName(s,i),x,y,1);
      });
      for(const s of v.stickers)prop(wear,s.prop,s.x,s.y,.93,s.rotation);
      paint();
    },
    lookAt(x:number){if(reduced.matches)return;look=Math.round(Math.max(-5,Math.min(5,(x-300)/45)));paint();},
    react(pose:string,p:Point,propId?:string,tool?:string){
      emotion=pose;until=performance.now()+820;
      if(!reduced.matches){
        for(let i=0;i<6;i++){
          const water=tool==='shower'||tool==='spray';
          const bubbles=['toothbrush','sponge','swab','cream'].includes(tool??'');
          const falling=water||tool==='icepack';
          const decoration=i===0&&propId?propId:water?'drip':bubbles?'bubbles':
            tool==='icepack'?'chill':tool==='wrap'&&i===0?'cast':tool==='bandage'&&i===0?'bandage':null;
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
