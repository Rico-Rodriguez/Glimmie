import art from './character.cjs';
import {kit} from './atelier.js';
export default async function generate(){
 const icon=art.doll({back:'hb_buns',front:'hf_wispy'})+art.fit(art.salon['clip-bow'],678,202,146);
 await kit('salon','Salon',['storybook-salon-berry'],icon,'178 0 668 668',['dressup']);
}
