import { Application, Assets, Container, Sprite, Texture } from 'pixi.js';

export async function clinic(host: HTMLElement) {
  const app = new Application();
  await app.init({ width:600, height:550, resolution:Math.min(2,devicePixelRatio),
    preference:'webgl', backgroundAlpha:0, autoStart:false, antialias:true });
  const textures:Record<string,Texture> = {};
  const motion = matchMedia('(prefers-reduced-motion: reduce)');
  const points = await (await fetch('/room/anchors.json')).json();
  await Promise.all(['bunny','sad','open','blink','happy','frown','smile','grin',
    'scrape','scrapeClean','bandage','heart'].map(async id=>{
    textures[id] = await Assets.load('/room/'+id+'.png');
  }));
  host.append(app.canvas);
  const patient = new Container();
  patient.y = -110;
  app.stage.addChild(patient);
  function sprite(id:string, x:number,y:number,width:number,height:number) {
    const s=new Sprite(textures[id]);
    s.anchor.set(.5);
    s.position.set(x,y);
    s.width=width;
    s.height=height;
    patient.addChild(s);
    return s;
  }
  sprite('bunny',300,330,600,660);
  const eye = sprite('sad',300,points.eye[1]-2,248,120);
  const mouth = sprite('frown',points.mouth[0],points.mouth[1]+6,80,50);
  const prop = sprite('scrape',points.paw[0],points.paw[1],140,140);
  const hearts=Array.from({length:9},(_,i)=>sprite('heart',0,0,38+i%3*11,38+i%3*11));
  let step=0, frame=0;
  const eyeId=()=>['sad','open','happy'][step];
  function pose(next:number, reward=false) {
    step=next;
    cancelAnimationFrame(frame);
    eye.texture=textures[eyeId()];
    mouth.texture=textures[['frown','smile','grin'][step]];
    prop.texture=textures[['scrape','scrapeClean','bandage'][step]];
    for (const h of hearts) h.visible=false;
    app.render();
    if (!reward || motion.matches) return;
    const start=performance.now();
    function float(now:number) {
      const t=Math.min(1,(now-start)/2400);
      hearts.forEach((h,i)=>{
        h.visible=t<1;
        h.alpha=Math.sin(Math.PI*t);
        h.x=80+i*55+12*Math.sin(6*t+i);
        h.y=550-(i%3)*65-t*365;
        h.rotation=.3*Math.sin(i+t*5);
      });
      app.render();
      if (t<1 && !document.hidden) frame=requestAnimationFrame(float);
    }
    frame=requestAnimationFrame(float);
  }
  setInterval(()=>{
    if (step===2 || motion.matches || document.hidden) return;
    eye.texture=textures.blink;
    app.render();
    setTimeout(()=>{eye.texture=textures[eyeId()];app.render();},145);
  },4850);
  app.canvas.addEventListener('webglcontextrestored',()=>pose(step));
  document.addEventListener('visibilitychange',()=>{if (!document.hidden) pose(step);});
  return pose;
}
