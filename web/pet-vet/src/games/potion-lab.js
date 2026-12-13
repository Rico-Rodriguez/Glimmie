// Storybook Potion Lab's frog, face geometry, ingredients, paddle and glassware.
const art = (name, alt) => ({ src: `game-art/potion-lab/${name}.svg`, alt });
const pick = (id, label, icon) => ({ id, label, icon, art: art(id, label) });

export default {
  id: 'potion-lab', title: 'Potion Lab', icon: '🧪',
  hero: art('bench', 'A smiling frog on a cushion beside a bubbling cauldron'),
  activities: [{
    id: 'magic-brew', title: 'Brew with Frog', icon: '🐸', photo: true,
    steps: [
      {
        goal: 'Add a magical ingredient', icon: '✨', suggested: 'glitter',
        anchor: { x: 69, y: 26, size: 38 },
        choices: [
          pick('glitter', 'Star glitter', '⭐'),
          pick('rose', 'Fairy rose', '🌹'),
          pick('berry', 'Bubble berry', '🫐'),
        ],
      },
      {
        goal: 'Swirl the bubbles', icon: '🌀',
        anchor: { x: 79, y: 22, size: 29 },
        choices: [pick('stir', 'Stir with the paddle', '🥄')],
      },
      {
        goal: 'Fill a bottle for Frog', icon: '🧪', suggested: 'heart',
        anchor: { x: 35, y: 73, size: 29 },
        choices: [pick('heart', 'Heart bottle', '💗'), pick('star', 'Star bottle', '🌟')],
      },
    ],
  }],
};
