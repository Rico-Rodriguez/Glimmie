// Every choice has its own seat; shuffle only reorders independent tasks.
const art = (name, alt) => ({ src: 'game-art/tidy/' + name + '.svg', alt });
const toy = (id, label, icon) => ({ id, label, icon, art: art(id, label) });
const seat = (x, goal, icon, ...choices) => ({
  goal, icon, choices, anchor: { x, y: 66, size: 27 }
});
const bear = toy('bear', 'Teddy bear', '🧸');
const bunny = toy('bunny', 'Bunny', '🐰');
const cat = toy('cat', 'Kitten', '🐱');
const car = toy('car', 'Toy car', '🚗');
const duck = toy('duck', 'Rubber duck', '🐤');
const ball = toy('ball', 'Ball', '⚽');
const book = toy('book', 'Book', '📗');
const star = toy('star', 'Star', '⭐');

export default {
  id: 'tidy', title: 'Tidy', icon: '🧸',
  hero: art('shelf', 'Three cozy toy cubbies under a gold star'),
  activities: [
    { id: 'classic', title: 'Classic', icon: '🧸', steps: [
      seat(20, 'Put a soft toy away', '🧸', bear, bunny, cat),
      seat(50, 'Park a rolling toy', '🚗', car, ball),
      seat(80, 'Fill the last little nook', '🐤', duck, star, book)
    ] },
    { id: 'shuffle', title: 'Shuffle', icon: '🔀', shuffle: true,
      hero: art('mix', 'A duck marks the mixed-up cubbies'), steps: [
        seat(20, 'Pack a snack', '🍎', toy('apple', 'Apple', '🍎'), toy('carrot', 'Carrot', '🥕')),
        seat(50, 'Put school things away', '✏️', book, toy('pencil', 'Pencil', '✏️')),
        seat(80, 'Put a toy away', '⚽', ball, car, duck)
      ] },
    { id: 'unpacking', title: 'Unpacking', icon: '📦',
      hero: art('unpack', 'An open moving box and three empty shelves'), steps: [
        seat(50, 'Unpack a bedtime friend', '📦', bunny, cat, bear),
        seat(20, 'Set out a bedside treasure', '⏰', toy('clock', 'Alarm clock', '⏰'), toy('music', 'Music box', '🎵')),
        seat(80, 'Decorate your new room', '🪴', toy('plant', 'Plant', '🪴'), toy('pig', 'Piggy bank', '🐷'), star)
      ] }
  ]
};
