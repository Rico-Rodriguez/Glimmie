export type Award = {id:string; amount:number};
export interface RealApi {
  read(): any;
  coins(): number;
  save(data:any, award?:Award): Promise<boolean>;
  home():void;
  sound(id:string):void;
  muted():boolean;
  toggleMute():boolean;
  onChange(fn:(snapshot:any)=>void):()=>void;
}
