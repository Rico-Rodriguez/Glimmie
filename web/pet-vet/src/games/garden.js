// Native Garden farmstand families: flowers, jam and edible produce.
const art = (name, alt) => ({ src: 'game-art/garden/' + name + '.svg', alt });
const pick = (id, label, icon) => ({ id, label, icon, art: art(id, label) });
const water = {
  goal: 'Give the seeds a drink', icon: '💧', anchor: { x: 21, y: 15, size: 23 },
  choices: [pick('can', 'Tip the watering can', '🚿'), pick('rain', 'Sprinkle rain', '💧')]
};
const grow = (...choices) => ({
  goal: 'Grow a crop', icon: '🌱', choices, anchor: { x: 27, y: 55, size: 42 }
});
const serve = (id, label, icon) => ({
  goal: label, icon, choices: [pick(id, label, icon)], anchor: { x: 75, y: 57, size: 26 }
});
const flowers = grow(pick('sunflower', 'Sunflower', '🌻'), pick('tulip', 'Tulip', '🌷'), pick('daisy', 'Daisy', '🌼'));
const berry = pick('strawberry', 'Strawberry', '🍓');
const pumpkin = pick('pumpkin', 'Pumpkin', '🎃');

export default {
  id: 'garden', title: 'Garden', icon: '🌻',
  hero: art('yard', 'A soft patch of soil beside Bunny’s farmstand'),
  activities: [
    { id: 'bouquet', title: 'Flowers', icon: '💐', steps: [
      water, flowers, serve('bouquet', 'Give Bunny a bouquet', '💐')
    ] },
    { id: 'jam', title: 'Jam', icon: '🍓', steps: [
      water, grow(berry, pumpkin), serve('jam', 'Make a jar of jam', '🫙')
    ] },
    { id: 'basket', title: 'Harvest', icon: '🧺', steps: [
      water, grow(pick('carrot', 'Carrots', '🥕'), pick('tomato', 'Tomatoes', '🍅'), pumpkin),
      serve('basket', 'Pack a harvest basket', '🧺')
    ] },
    { id: 'pollinate', title: 'Little helpers', icon: '🐝', steps: [
      water, flowers,
      { goal: 'Bring a flower friend', icon: '🐝', anchor: { x: 43, y: 24, size: 16 },
        choices: [pick('bee', 'Help a bee land', '🐝'), pick('butterfly', 'Help a butterfly land', '🦋')] }
    ] }
  ]
};
