// A keepsake spread using Glimmie's Pizza finds and Potion Lab character art.
// The shared photo/creation store retains the exact sticker picks, not a reroll.
const art = (name, alt) => ({ src: `game-art/sticker-book/${name}.svg`, alt });
const pick = (id, label, icon) => ({ id, label, icon, art: art(id, label) });

export default {
  id: 'sticker-book', title: 'Sticker Book', icon: '📔',
  hero: art('album', 'Open sticker album with two empty circles'),
  activities: [{
    id: 'storybook', title: 'Make a keepsake', icon: '📖', photo: true,
    steps: [
      {
        goal: 'Stick a favorite on the left', icon: '📖', suggested: 'frog',
        anchor: { x: 27, y: 44, size: 35 },
        choices: [
          pick('frog', 'Frog friend', '🐸'),
          pick('party', 'Pizza slice', '🍕'),
          pick('cheese', 'Stretchy cheese', '🧀'),
        ],
      },
      {
        goal: 'Decorate the other page', icon: '🌈', suggested: 'rainbow',
        anchor: { x: 73, y: 38, size: 31 },
        choices: [
          pick('rainbow', 'Rainbow', '🌈'),
          pick('cloud', 'Fluffy cloud', '☁️'),
          pick('rose', 'Fairy rose', '🌹'),
        ],
      },
      {
        goal: 'Seal the page', icon: '💌', suggested: 'star',
        anchor: { x: 85, y: 70, size: 16 },
        choices: [pick('star', 'Sparkle seal', '✨'), pick('heart', 'Heart seal', '💗')],
      },
    ],
  }],
};
