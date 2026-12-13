export default {
  id:'pet-vet',title:'Pet Vet',icon:'🐰',hero:{src:'room/icon.png',alt:'Bunny'},
  activities:[{id:'paw',title:'Bunny care',icon:'🩹',steps:[
    {goal:'Clean the paw',icon:'🫧',choices:[{id:'swab',label:'Swab',icon:'🫧',art:{src:'room/tool-swab.png',alt:'Cotton swab'}}]},
    {goal:'Cover the scrape',icon:'🩹',choices:[{id:'bandage',label:'Bandage',icon:'🩹',art:{src:'room/tool-bandage.png',alt:'Bandage'}}]}
  ]}]
};
