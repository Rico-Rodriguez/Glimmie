export type Award = {id:string; amount:number};
export interface RealApi {
  read(): any;
  readRoom(id:string):any;
  owns(id:string):boolean;
  purchase(data:any,id:string,cost:number):Promise<boolean>;
  coins(): number;
  save(data:any, award?:Award): Promise<boolean>;
  home():void;
  sound(id:string):void;
  muted():boolean;
  toggleMute():boolean;
  onChange(fn:(snapshot:any)=>void):()=>void;
}
