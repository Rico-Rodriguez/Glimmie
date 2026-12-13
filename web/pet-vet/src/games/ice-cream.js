// These are the four distinct counters and customers from storybook-icecream.
const art = (name, alt) => ({ src: 'game-art/ice-cream/' + name + '.svg', alt });
const pick = (id, label, icon) => ({ id, label, icon, art: art(id, label) });
const place = (y, size, goal, icon, ...choices) => ({
  goal, icon, choices, anchor: { x: 50, y, size }
});
const cone = place(64, 21, 'Choose a cone', '🍦',
  pick('waffle', 'Waffle cone', '🧇'), pick('cocoa', 'Chocolate cone', '🍫'));
const cream = pick('cream', 'Whipped cream', '☁️');
const cherry = pick('cherry', 'Cherry', '🍒');
const wafer = pick('wafer', 'Wafer', '🍪');
const serve = (y) => place(y, 13, 'Top it and serve', '🛎️', cherry, cream, wafer);
const counter = (id, title, icon, alt, ...steps) => ({ id, title, icon, hero: art(id, alt), steps });

export default {
  id: 'ice-cream', title: 'Ice Cream', icon: '🍦',
  hero: art('scoop', 'Bunny at the ice cream counter'),
  activities: [
    counter('scoop', 'Scoops', '🍨', 'Bunny by the ice cream tubs',
      cone,
      place(35, 26, 'Scoop a flavor', '🍨', pick('vanilla', 'Vanilla', '🌼'), pick('berry', 'Strawberry', '🍓'),
        pick('chocolate', 'Chocolate', '🍫'), pick('mint', 'Mint', '🌿')),
      serve(20)),
    counter('soft', 'Soft serve', '🍦', 'Fox beside the soft serve machine',
      cone,
      place(32, 24, 'Pull the swirl lever', '🍦', pick('twist', 'Twist', '🌀'), pick('sunshine', 'Mango', '🥭'),
        pick('pink', 'Strawberry', '🍓'), pick('fudge', 'Chocolate', '🍫')),
      serve(14)),
    counter('smoothie', 'Smoothie', '🥤', 'Kitten beside the fruit blender',
      place(61, 17, 'Set out a glass', '🥛', pick('glass', 'Tall glass', '🥛')),
      place(61, 17, 'Blend and pour', '🥤', pick('blend-banana', 'Banana', '🍌'), pick('blend-strawberry', 'Strawberry', '🍓'),
        pick('blend-blueberry', 'Blueberry', '🫐'), pick('blend-mango', 'Mango', '🥭')),
      place(39, 19, 'Finish and serve', '🥤', pick('straw', 'Add a straw', '🥤'), cream, cherry)),
    counter('bingsu', 'Bingsu', '🍧', 'Panda by the ice shaver',
      place(67, 33, 'Set out a bowl', '🥣', pick('bowl', 'Bingsu bowl', '🥣')),
      place(43, 32, 'Shave fluffy snow', '❄️', pick('snow', 'Shave the ice', '❄️')),
      place(29, 22, 'Top the snow and serve', '🍧', pick('berries', 'Strawberries', '🍓'), pick('mango', 'Mango cubes', '🥭'),
        pick('beans', 'Red beans', '🫘'), pick('rice', 'Rice cakes', '🍡')))
  ]
};
