import type {Award} from './api';

export type Room=string;
type Book={v:1;rev:number;coins:number;hash:string;receipts:Record<string,number>;album?:Record<string,string[]>;purchases?:Record<string,number>;games:Partial<Record<Room,any>>};
type Commit={room:Room;data:any;award?:Award;purchase?:{id:string;cost:number};rev:number}|{recover:true}|{restore:Book};
type Checks=Record<Room,(x:any)=>boolean>;
const natural=(n:number)=>Number.isSafeInteger(n)&&n>=0;
const validFind=(id:unknown):id is string=>typeof id==='string'&&/^[A-Za-z0-9_-]{1,80}$/.test(id);
export function discoveries(book:Book,room:Room):string[]{
  const live=book.games[room]?.finds;
  return [...new Set([...(book.album?.[room]??[]),...(Array.isArray(live)?live.filter(validFind):[])])];
}
function seal(book:Book){
  // Revision and payload checksum detect malformed/incomplete records, not malicious edits.
  let h=2166136261;
  const text=JSON.stringify({...book,hash:''});
  for(let i=0;i<text.length;i++)h=Math.imul(h^text.charCodeAt(i),16777619);
  return (h>>>0).toString(16).padStart(8,'0');
}
const blank=():Book=>({v:1,rev:0,coins:0,hash:'',receipts:{},games:{}});
function sane(book:Book,checks:Checks){
  try{
    if(!book||book.v!==1||!natural(book.rev)||!natural(book.coins)||book.hash!==seal(book)||
       !book.receipts||Array.isArray(book.receipts)||typeof book.receipts!=='object'||
       !book.games||Array.isArray(book.games)||typeof book.games!=='object')return false;
    let sum=0;
    for(const [id,n] of Object.entries(book.receipts)){
      const room=id.split(':',1)[0];
      if(!Object.hasOwn(checks,room)||!/^[-a-z]+:[A-Za-z0-9:_-]{1,160}$/.test(id)||!natural(n)||n<1||n>(room==='fairies'?7:5))return false;
      sum+=n;
    }
    for(const [id,state] of Object.entries(book.games))if(!Object.hasOwn(checks,id)||!checks[id as Room](state))return false;
    if(book.album!==undefined){
      if(!book.album||typeof book.album!=='object'||Array.isArray(book.album))return false;
      for(const [room,ids] of Object.entries(book.album)){
        if(!Object.hasOwn(checks,room)||!Array.isArray(ids)||!ids.every(validFind)||new Set(ids).size!==ids.length)return false;
      }
    }
    if(book.purchases!==undefined){
      if(!book.purchases||typeof book.purchases!=='object'||Array.isArray(book.purchases))return false;
      for(const [id,cost] of Object.entries(book.purchases)){
        if(!/^[A-Za-z0-9_-]+\/[A-Za-z0-9_-]{1,100}$/.test(id)||!natural(cost)||cost<1||cost>10000)return false;
        sum-=cost;
      }
    }
    return sum===book.coins;
  }catch{return false;}
}
export function open(){
  return new Promise<IDBDatabase>((resolve,reject)=>{
    const r=indexedDB.open('glimmie-real-v1',1);
    r.onupgradeneeded=()=>r.result.createObjectStore('saves');
    r.onblocked=r.onerror=()=>reject(Error('Cannot open storage.'));
    r.onsuccess=()=>{r.result.onversionchange=()=>r.result.close();resolve(r.result);};
  });
}

export function transact(db:IDBDatabase,checks:Checks,command?:Commit){
  return new Promise<Book>((resolve,reject)=>{
    let tx:IDBTransaction;
    try{tx=db.transaction('saves','readwrite',{durability:'strict'});}
    catch{tx=db.transaction('saves','readwrite');}
    const s=tx.objectStore('saves');
    const source=s.get('current'),copy=s.get('backup'),initialized=s.get('created');
    let result:Book;
    let message='Could not save. Check free space or retry.';
    tx.onabort=()=>reject(Error(message));
    tx.oncomplete=()=>resolve(result);
    initialized.onsuccess=()=>{
      try{
        const fresh=source.result===undefined&&copy.result===undefined&&initialized.result===undefined;
        let next=source.result;
        if(command&&('recover' in command||'restore' in command)){
          const sourceValid=sane(next,checks);
          if('recover' in command&&sourceValid)throw Error('Already healthy. Please reopen.');
          const replacement='recover' in command?copy.result:command.restore;
          if(!sane(replacement,checks))throw Error('That copy is not readable. Nothing was replaced.');
          if(next!==undefined)s.put(next,'archive:'+crypto.randomUUID());
          const mirrored=sane(copy.result,checks);
          if(mirrored&&(!sourceValid||next.hash!==copy.result.hash))s.put(copy.result,'archive:'+crypto.randomUUID());
          next={...replacement,rev:Math.max(replacement.rev,sourceValid?next.rev:0,mirrored?copy.result.rev:0)+1};
        }else{
          if(fresh)next=blank();
          else if(!sane(next,checks))throw Error('This save is unreadable. The original is protected.');
          if(command){
            if(command.rev!==next.rev)throw Error('This book changed in another tab. Reopen to see the latest visit.');
            if(!checks[command.room](command.data))throw Error('This checkpoint is not safe to store. Your earlier visit is intact.');
            if(command.purchase){
              const {id,cost}=command.purchase;
              if(command.room!=='treasure-shop'||command.award||cost>next.coins||Object.hasOwn(next.purchases??{},id))
                throw Error('Purchase not applied. Reopen to check the balance.');
              next.purchases??={};next.purchases[id]=cost;next.coins-=cost;
            }
            // Union only real source finds; replacing a draft may not retract a sticker.
            const previous=discoveries(next,command.room);
            next.games[command.room]=command.data;
            const earned=[...new Set([...previous,...discoveries(next,command.room)])];
            if(earned.length){next.album??={};next.album[command.room]=earned;}
            if(command.award){
              const token=command.room+':'+command.award.id;
              if(!Object.hasOwn(next.receipts,token)){
                next.receipts[token]=command.award.amount;
                next.coins+=command.award.amount;
              }
            }
            next.rev++;
          }
        }
        if(command||fresh){
          next.hash=seal(next);
          if(!sane(next,checks))throw Error('Invalid checkpoint. Nothing changed.');
          s.put(true,'created');s.put(next,'backup');s.put(next,'current');
        }
        result=next;
      }catch(e){message=(e as Error).message;tx.abort();}
    };
  });
}
export async function archives(db:IDBDatabase,checks:Checks){
  return new Promise<Book[]>((resolve,reject)=>{
    const tx=db.transaction('saves','readonly');
    const query=tx.objectStore('saves').getAll(IDBKeyRange.bound('archive:','archive;'));
    tx.oncomplete=()=>resolve(query.result.filter(v=>sane(v,checks)).sort((a,b)=>b.rev-a.rev));
    tx.onabort=()=>reject(Error('Could not read local archives.'));
  });
}
