const art = (name, alt) => ({ src: 'game-art/aquarium/' + name + '.svg', alt });
const pick = (id, label, icon) => ({ id, label, icon, art: art(id, label) });
const fish = {
  goal: 'Choose a swimming buddy', icon: '🐠', anchor: { x: 39, y: 44, size: 42 },
  choices: [pick('goldfish', 'Goldfish', '🐟'), pick('clownfish', 'Clownfish', '🐠'), pick('axolotl', 'Axolotl', '🩷')]
};
const snack = {
  goal: 'Feed your little friend', icon: '🫧', anchor: { x: 71, y: 35, size: 16 },
  choices: [pick('pellets', 'Pearl pellets', '🫧'), pick('flakes', 'Fish flakes', '🥫')]
};
const decorate = {
  goal: 'Make a home in the sand', icon: '🏰', anchor: { x: 52, y: 68, size: 25 },
  choices: [pick('castle', 'Castle', '🏰'), pick('bridge', 'Bridge', '🌉'), pick('bubbler', 'Bubbler', '🫧')]
};

export default {
  id: 'aquarium', title: 'Aquarium', icon: '🐠',
  hero: art('tank', 'A blue lagoon with coral, seaweed and a sandy bottom'),
  activities: [
    { id: 'care', title: 'Fish care', icon: '🐠', steps: [
      fish, snack, { goal: 'Polish the glass', icon: '🧽', anchor: { x: 77, y: 59, size: 19 },
        choices: [pick('wipe', 'Wipe the glass', '🧽')] }
    ] },
    { id: 'hatch', title: 'Hatch', icon: '🥚', steps: [
      { goal: 'Nestle an egg in the sand', icon: '🥚', anchor: { x: 39, y: 69, size: 15 },
        choices: [pick('pink', 'Spotted egg', '🔴'), pick('mint', 'Swirly egg', '🌀'), pick('lilac', 'Star egg', '⭐')] },
      { goal: 'Help a baby hatch', icon: '🐣', anchor: { x: 39, y: 40, size: 33 },
        choices: [pick('bunny', 'Sea bunny', '🐰'), pick('narwhal', 'Narwhal', '🐳'), pick('axolotl', 'Axolotl', '🩷')] },
      snack
    ] },
    { id: 'hoop', title: 'Hoop trick', icon: '⭕', steps: [
      fish, { goal: 'Bring the hoop to your fish', icon: '⭕', anchor: { x: 70, y: 46, size: 23 },
        choices: [pick('hoop', 'Swim through the hoop', '⭕')] }
    ] },
    { id: 'reef', title: 'Reef friends', icon: '🪸', steps: [
      decorate,
      { goal: 'Invite a visitor', icon: '🐢', anchor: { x: 34, y: 34, size: 28 },
        choices: [pick('turtle', 'Turtle', '🐢'), pick('octopus', 'Octopus', '🐙')] },
      { goal: 'Find a surprise', icon: '🐚', anchor: { x: 76, y: 76, size: 19 },
        choices: [pick('pearl', 'Hidden pearl', '🐚'), pick('crab', 'Hermit crab', '🦀')] }
    ] }
  ]
};
