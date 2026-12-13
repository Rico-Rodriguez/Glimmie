// Original parcel artwork; charms from Glimmie's storybook-pizza and storybook-potionlab.
const art = (name, alt) => ({ src: `game-art/treasure-shop/${name}.svg`, alt });

export default {
  id: 'treasure-shop', title: 'Treasure Shop', icon: '🎁',
  hero: art('parcel', 'A gift box waiting for a treasure'),
  activities: [{
    id: 'shelf', title: 'Wrap a treasure', icon: '🎁', reward: 0,
    steps: [
      {
        goal: 'Pick a gift box', icon: '🎀', suggested: 'rose-wrap',
        anchor: { x: 50, y: 50, size: 100 },
        choices: [
          { id: 'rose-wrap', label: 'Pink ribbon', icon: '🎀', art: art('rose', 'Pink gift box') },
          { id: 'sky-wrap', label: 'Sky ribbon', icon: '🩵', art: art('sky', 'Blue gift box') },
        ],
      },
      {
        // Only this final step may spend play coins. The engine checks ownership,
        // records the item and debits the balance in the same transaction.
        goal: 'Choose a treasure', icon: '💝', suggested: 'heart-charm',
        anchor: { x: 50, y: 62, size: 31 },
        choices: [
          { id: 'heart-charm', label: 'Free heart charm', icon: '💗', cost: 0, art: art('heart', 'Heart charm') },
          { id: 'star-cutter', label: 'Star pizza cutter', icon: '⭐', cost: 5, art: art('cutter', 'Star cutter') },
          { id: 'mermaid-wave', label: 'Mermaid wave', icon: '🌊', cost: 5, art: art('wave', 'Mermaid wave') },
          { id: 'chef-medal', label: 'Chef medal', icon: '🏅', cost: 5, art: art('medal', 'Chef medal') },
        ],
      },
    ],
  }],
};
