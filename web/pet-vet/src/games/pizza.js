// Layer the native storybook-pizza crust and toppings on a wooden board.
const art = (name, alt) => ({ src: `game-art/pizza/${name}.svg`, alt });
const pick = (id, label, icon) => ({ id, label, icon, art: art(id, label) });

export default {
  id: 'pizza', title: 'Pizza', icon: '🍕',
  hero: art('board', 'Dough and a rolling pin on the pizza board'),
  activities: [{
    id: 'pizzeria', title: 'Make a pizza', icon: '🍕', photo: true,
    steps: [
      {
        goal: 'Shape the dough', icon: '🫓', suggested: 'heart',
        anchor: { x: 50, y: 49, size: 92 },
        choices: [pick('heart', 'Heart pizza', '🧡'), pick('round', 'Round pizza', '🟠')],
      },
      {
        goal: 'Add toppings', icon: '🍅', suggested: 'pepperoni',
        anchor: { x: 50, y: 49, size: 65 },
        choices: [
          pick('pepperoni', 'Pepperoni', '🔴'),
          pick('mushroom', 'Mushrooms', '🍄'),
          pick('basil', 'Fresh basil', '🌿'),
        ],
      },
      {
        goal: 'Bake until golden', icon: '🔥',
        anchor: { x: 50, y: 15, size: 42 },
        choices: [pick('oven', 'Bake the pizza', '🔥')],
      },
      {
        goal: 'Cut four slices', icon: '🍕',
        anchor: { x: 50, y: 49, size: 78 },
        choices: [pick('slice', 'Slice the pizza', '🍕')],
      },
    ],
  }],
};
