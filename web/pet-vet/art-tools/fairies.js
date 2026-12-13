import art from './character.cjs';
import {kit} from './atelier.js';
export default async function generate(){
 await kit('fairies','Fairies',['fairies-berry'],art.fit(art.fairy['wing-heart'],250,260,489)+art.fit(art.fairy['fairy-heart'],250,243,400,469),'0 0 500 500');
}
