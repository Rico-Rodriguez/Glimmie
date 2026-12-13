import { catalog, itemKey, steps } from './catalog';

export type Draft={run:number;picks:string[]};
export type Creation=Draft & {key:string;reward:number;cost:number};
export type World={
  version:2; rev:number; coins:number; opening:number; owned:string[];
  creations:Creation[]; drafts:Record<string,Draft>;
};
export type Action={kind:'choose';id:string}|{kind:'undo'|'again'};
export const draft=(world:World,key:string):Draft=>world.drafts[key]??{run:1,picks:[]};
const natural=(n:number)=>Number.isSafeInteger(n)&&n>=0;
const room='pet-vet/paw';
function start(legacy:any):World {
  const w:World={version:2,rev:0,coins:0,opening:0,owned:[],creations:[],drafts:{}};
  if(legacy===undefined) return w;
  if(!legacy || legacy.version!==1 || !natural(legacy.visit) || !legacy.visit ||
     ![0,1,2].includes(legacy.step)||!natural(legacy.coins)||
     legacy.receipt!==legacy.visit-(legacy.step===2?0:1)||legacy.coins!==legacy.receipt*5)
    throw Error('Unreadable legacy visit');
  w.coins=legacy.coins;
  w.opening=legacy.coins-(legacy.step===2?5:0);
  w.drafts[room]={run:legacy.visit,picks:['swab','bandage'].slice(0,legacy.step)};
  if(legacy.step===2) w.creations.push({...w.drafts[room],key:room,reward:5,cost:0});
  return w;
}

function inspect(key:string,d:Draft) {
  if(!d||!natural(d.run)||!d.run||!Array.isArray(d.picks)) throw Error('Draft');
  const {activity}=catalog.get(key)!;
  const list=steps(activity,d.run);
  const choices=d.picks.map((id,i)=>{
    const choice=list[i].choices.find(c=>c.id===id);
    if(!choice) throw Error('Choice');
    return choice;
  });
  return {done:choices.length===list.length,activity,last:choices.at(-1)};
}
export function valid(w:World) {
  try{
    if(w?.version!==2 || !natural(w.rev)||!natural(w.coins)||!natural(w.opening) ||
       !Array.isArray(w.creations)||!Array.isArray(w.drafts)&&(!w.drafts||typeof w.drafts!=='object')||
       Array.isArray(w.drafts)||!Array.isArray(w.owned)) return false;
    let balance=w.opening;
    const receipts=new Map<string,Creation>(), owned=new Set<string>();
    for(const c of w.creations){
      const {done,activity,last}=inspect(c.key,c);
      const token=c.key+':'+c.run;
      if(!done||receipts.has(token)||!natural(c.reward)||!natural(c.cost)||c.reward!==(activity.reward??5))return false;
      const product=itemKey(c.key,last!);
      const price=owned.has(product)?0:(last!.cost??0);
      if(c.cost!==price||price>balance)return false;
      if(last!.cost!==undefined)owned.add(product);
      receipts.set(token,c);
      balance+=c.reward-price;
    }
    for(const [key,d] of Object.entries(w.drafts)){
      const {done}=inspect(key,d);
      const receipt=receipts.get(key+':'+d.run);
      if(done!==!!receipt||receipt&&JSON.stringify(d.picks)!==JSON.stringify(receipt.picks))return false;
    }
    return w.creations.every(c=>w.drafts[c.key]?.run>=c.run)&&balance===w.coins&&
      owned.size===w.owned.length&&[...owned].every(id=>w.owned.includes(id));
  }catch{return false;}
}

// Called only in the same exclusive transaction as the compare-and-swap revision.
function apply(w:World,key:string,action:Action) {
  const current=draft(w,key);
  const {done,activity}=inspect(key,current);
  const list=steps(activity,current.run);
  if(action.kind==='again'&&done) w.drafts[key]={run:current.run+1,picks:[]};
  else if(action.kind==='undo'&&!done&&current.picks.length) current.picks.pop();
  else if(action.kind==='choose'&&!done){
    const c=list[current.picks.length].choices.find(x=>x.id===action.id);
    if(!c)return false;
    const product=itemKey(key,c);
    const cost=w.owned.includes(product)?0:(c.cost??0);
    if(cost>w.coins)return false;
    current.picks.push(c.id);
    w.drafts[key]=current;
    if(current.picks.length===list.length){
      if(w.creations.some(x=>x.key===key&&x.run===current.run))throw Error('Duplicate receipt');
      if(c.cost!==undefined&&!w.owned.includes(product)) w.owned.push(product);
      const reward=activity.reward??5;
      w.coins+=reward-cost;
      w.creations.push({key,run:current.run,picks:[...current.picks],reward,cost});
    }
  }else return false;
  w.rev++;
  return true;
}
export function openSave():Promise<IDBDatabase>{
  return new Promise((resolve,reject)=>{
    const r=indexedDB.open('glimmie-pet-vet',1);
    r.onupgradeneeded=()=>r.result.createObjectStore('visit');
    r.onerror=r.onblocked=()=>reject(Error('Storage unavailable'));
    r.onsuccess=()=>{r.result.onversionchange=()=>r.result.close();resolve(r.result);};
  });
}
type Intent={key:string;rev:number;action:Action}|'recover'|{restore:World};
export function checkpoint(db:IDBDatabase,intent?:Intent):Promise<{world:World;changed:boolean}>{
  return new Promise((resolve,reject)=>{
    let tx:IDBTransaction;
    try{tx=db.transaction('visit','readwrite',{durability:'strict'});}
    catch{tx=db.transaction('visit','readwrite');}
    const store=tx.objectStore('visit');
    const source=store.get('world'),backup=store.get('world-backup'),legacy=store.get('current'),prior=store.get('previous');
    let world:World,changed=false;
    tx.onabort=()=>reject(Error('Storage transaction failed'));
    tx.oncomplete=()=>resolve({world,changed});
    prior.onsuccess=()=>{
      try{
        const first=source.result===undefined&&backup.result===undefined;
        if(intent==='recover'||intent&&'restore' in intent){
          const copy=intent==='recover'?backup.result:intent.restore;
          if(!valid(copy)||intent==='recover'&&valid(source.result))throw Error('Recovery unavailable');
          // Keep the original verbatim, including unreadable records, for a later repair.
          if(source.result!==undefined)store.put(source.result,'archive:'+crypto.randomUUID());
          world={...copy,rev:Math.max(copy.rev,valid(source.result)?source.result.rev:0)+1};
          changed=true;
        } else {
          if(first&&legacy.result===undefined&&prior.result!==undefined)throw Error('Missing legacy visit');
          world=first?start(legacy.result):source.result;
          if(!valid(world))throw Error('Invalid saved game');
          if(intent&&intent.rev===world.rev){
            world=structuredClone(world);
            changed=apply(world,intent.key,intent.action);
          }
        }
        if(changed||first) {
          if(!valid(world))throw Error('Rejected transition');
          // Mirror the same acknowledged revision, not a pre-payout draft.
          store.put(world,'world-backup');
          store.put(world,'world');
        }
      }catch{tx.abort();}
    };
  });
}
