/* UX Lane A. Prototype only: no native game, persistent save, score, or economy. */
(function(root,factory){ const api=factory(); if(typeof module==="object")module.exports=api;else root.LaneA=api; })(globalThis,()=>{
  "use strict";
  const rooms={
    dress:{title:"Dress Up",tools:[],visitors:[]},
    fair:{title:"Fairies",tools:["tea","swing","brush","bubble"],
      visitors:[["Heart","tea"],["Cloud","swing"],["Blossom","brush"],["Moon","bubble"]]},
    salon:{title:"Salon",tools:["comb","clip","shower"],
      visitors:[["Ari","comb","clip"],["Mina","shower","comb"],["Jo","clip"]]},
    spa:{title:"Spa",tools:["duck","cucumber","towel","sponge"],
      visitors:[["Luz","duck"],["Kai","cucumber"],["Momo","sponge","towel"]]}
  };
  const doors=[
    {id:"makeup",icon:"lip",label:"Makeup vanity",need:["lip"],fixture:"Vanity"},
    {id:"nails",icon:"polish",label:"Nail salon",need:["polish"],fixture:"Manicure table"},
    {id:"pets",icon:"paw",label:"Pet corner",need:["paw"],fixture:"Pet bed"},
    {id:"playhouse",icon:"house",label:"Backyard playhouse",need:["watering"],fixture:"Garden door"},
    {id:"runway",icon:"runway",label:"Fashion runway",need:["outfit","walk"],fixture:"Curtains"},
    {id:"gallery",icon:"album",label:"Photo album",need:["camera"],fixture:"Photo shelf"}
  ];
  const scenes={
    makeup:{tools:["lip","brush"], target:"face",wish:"lip"},
    nails:{tools:["polish","brush"], target:"nail",wish:"polish"},
    pets:{tools:["paw","comb"],target:"pet",wish:"paw"},
    playhouse:{tools:["watering","bubble"],target:"garden",wish:"watering"},
    runway:{tools:["outfit","walk"],target:"stage",wish:"outfit"},
    gallery:{tools:["camera","album"],target:"photo",wish:"camera"}
  };
  const names={tea:"Pour tea",swing:"Give a swing",brush:"Pick a brush",bubble:"Blow bubbles",
    comb:"Comb",clip:"Bow clip",shower:"Rinse",duck:"Yellow duck",cucumber:"Cucumber slices",
    towel:"Towel",sponge:"Sponge",lip:"Lip color",polish:"Nail polish",paw:"Pet",house:"Playhouse",
    watering:"Watering can",runway:"Runway",album:"Photo album",outfit:"Pick outfit",walk:"Walk runway",
    camera:"Take a photo",face:"Face",nail:"Manicure cushion",pet:"Pet bed",garden:"Flower pot",
    stage:"Stage mark",photo:"Camera mark",wings:"Wings",vanity:"Vanity chair",bath:"Bath"};
  function begin(chapter="dress"){
    if(!Object.hasOwn(rooms,chapter))chapter="dress";
    return {chapter,door:null,index:0,step:0,phase:"need",armed:null,feedback:null,look:0};
  }
  function goal(s) {
    if(s.chapter==="dress")return doors.find(x=>x.id===s.door)?.need??[];
    return rooms[s.chapter].visitors[s.index].slice(1);
  }
  function tools(s){return s.chapter==="dress"?(scenes[s.door]?.tools??[]):rooms[s.chapter].tools;}
  function target(s){return scenes[s.door]?.target??{fair:"wings",salon:"vanity",spa:"bath"}[s.chapter];}
  function destination(s){
    if(s.chapter==="fair")return ({tea:"teaTable",swing:"swingSeat",brush:"wings",bubble:"visitor"})[goal(s)[s.step]];
    if(s.chapter==="spa")return ({duck:"bath",cucumber:"eyes",sponge:"bath",towel:"shoulders"})[goal(s)[s.step]];
    return target(s);
  }
  function advance(s,e){
    if(e.type==="wardrobe"&&s.chapter==="dress"&&!s.door)return {...s,look:(s.look+1)%3};
    if(e.type==="open"&&s.chapter==="dress"&&doors.some(x=>x.id===e.id))
      return {...begin("dress"),door:e.id,look:s.look};
    if(e.type==="back")return {...begin(s.chapter),look:s.look};
    if(!goal(s).length)return s;
    if(e.type==="next"&&s.phase==="delight"){
      if(s.chapter==="dress")return {...begin("dress"),look:s.look};
      return {...begin(s.chapter),index:(s.index+1)%rooms[s.chapter].visitors.length};
    }
    if(e.type==="retry"&&s.chapter==="dress"&&s.door==="runway"&&s.phase==="delight")
      return {...begin("dress"),door:"runway",look:s.look};
    if(s.phase==="delight")return s;
    const wanted=goal(s)[s.step];
    if(e.type==="tool"&&tools(s).includes(e.id)){
      if(e.id!==wanted)return {...s,armed:null,feedback:"match"};
      return {...s,armed:wanted,feedback:null};
    }
    if(e.type==="apply"&&s.armed===wanted&&e.id===destination(s)){
      const step=s.step+1;
      return {...s,step,look:s.door==="runway"&&wanted==="outfit"?(s.look+1)%3:s.look,phase:step===goal(s).length?"delight":"need",armed:null,feedback:null};
    }
    if(e.type==="apply")return {...s,feedback:s.armed?"place":"match"};
    return s;
  }
  return {rooms,doors,scenes,names,begin,goal,tools,target,destination,advance};
});
