// Layers are cropped from storybook-bakery, plus the tea party's fish pastry.
const art = (name, alt) => ({ src: 'game-art/bakery/' + name + '.svg', alt });
const pick = (id, label, icon) => ({ id, label, icon, art: art(id, label) });
const batter = {
  goal: 'Mix a bowl of batter', icon: '🥣', anchor: { x: 15, y: 74, size: 22 },
  choices: [pick('bowl', 'Stir the batter', '🥣'), pick('milk', 'Mix in milk', '🥛'), pick('eggs', 'Beat in eggs', '🥚')]
};
const toppings = [pick('cherry', 'Cherry', '🍒'), pick('rainbow', 'Rainbow', '🌈'),
  pick('star', 'Sugar star', '⭐'), pick('heart', 'Candy heart', '💗')];

function bake(id, title, icon, y, top, first = batter) {
  return {
    id, title, icon, steps: [
      first,
      { goal: 'Bake for Bear', icon: '🔥', anchor: { x: 50, y, size: 39 },
        choices: [pick(id, 'Bake the ' + title.toLowerCase(), icon)] },
      { goal: 'Top it and serve Bear', icon: '🛎️', anchor: { x: 50, y: top, size: 15 },
        choices: toppings }
    ]
  };
}

export default {
  id: 'bakery', title: 'Bakery', icon: '🧁',
  hero: art('counter', 'Bear by the warm oven, with a plate and a bell'),
  activities: [
    bake('cupcake', 'Cupcake', '🧁', 58, 36),
    bake('cake', 'Cake', '🎂', 61, 43),
    bake('fish', 'Bungeoppang', '🐟', 65, 53, {
      goal: 'Fill the fish pastry', icon: '🐟', anchor: { x: 15, y: 74, size: 17 },
      choices: [pick('berry', 'Strawberry filling', '🍓'), pick('chocolate', 'Chocolate filling', '🍫')]
    })
  ]
};
