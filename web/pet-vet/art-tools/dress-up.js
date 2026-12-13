import kitArt from './character.cjs';
import {kit} from './atelier.js';
export default async function generate(){
 await kit('dress-up','DressUp',Object.keys(kitArt.dress.backgrounds),kitArt.doll({outfit:'d_princess'})+kitArt.item('h_crown'),'150 10 724 724',['fairies']);
}
