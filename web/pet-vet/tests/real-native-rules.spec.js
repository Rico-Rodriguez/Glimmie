import { test, expect } from '@playwright/test';
import { ailments, complete, finish, firstClinic, patients, randomVisit, reset, tools, validVet,
  work } from '../src/real/vet-model.ts';

// The reference here is the current Swift model at 9f88ae4, not the archived simulator art.
const recipes = {
  mud:['sponge:240','shower:0.85'], thorns:['tweezers:tap'], scrape:['swab:150','bandage:tap'],
  cold:['thermometer:1.5','syrup:tap','tissue:140'], toothache:['icepack:1.3','toothbrush:220'],
  fleas:['comb:80'], rash:['cream:120'], tummy:['stethoscope:1.6','syrup:tap'],
  sprain:['icepack:1.2','wrap:tap'], leaves:['brush:100']
};

test('current native clinic: 16 patients, 20 tools, ten complete treatment chains', () => {
  expect(patients).toHaveLength(16);
  expect(new Set(patients).size).toBe(16);
  expect([...tools].sort()).toEqual(('sponge shower towel tweezers swab bandage thermometer syrup tissue ' +
    'toothbrush icepack comb cream stethoscope wrap brush treat bow spray feather').split(' ').sort());
  expect(Object.keys(ailments).sort()).toEqual(Object.keys(recipes).sort());
  for(const [kind, recipe] of Object.entries(ailments)) {
    expect(recipe.steps.map(s => s.tool + ':' + (s.rub ?? s.hold ?? 'tap'))).toEqual(recipes[kind]);
    const spot = {kind, anchor:recipe.places[0], stage:0, progress:0, wipe:0};
    for (const [i, step] of recipe.steps.entries()) {
      expect(spot.stage).toBe(i);
      expect(work(spot,'feather',999,999)).toBe(false);
      expect(spot.progress).toBe(0);
      if (step.rub || step.hold) {
        expect(work(spot,step.tool,(step.rub || 0)/2,(step.hold || 0)/2)).toBe(false);
        expect(spot.progress).toBeCloseTo(0.5);
      }
      expect(work(spot,step.tool,step.rub || 0,step.hold || 0)).toBe(true);
    }
    expect(complete({spots:[spot]})).toBe(true);
  }
});

test('early tissue and towel follow native alternatives without skipping medicine', () => {
  const cold = {kind:'cold',anchor:'nose',stage:0,progress:0,wipe:0};
  work(cold,'tissue',140,0);
  expect(cold.wipe).toBe(1);
  expect(cold.stage).toBe(0);
  expect(work(cold,'syrup',0,0)).toBe(false);
  work(cold,'thermometer',0,1.5);
  work(cold,'syrup',0,0);
  expect(cold.stage).toBe(3);
  const mud = {kind:'mud',anchor:'pawL',stage:0,progress:0,wipe:0};
  work(mud,'sponge',240,0);
  expect(work(mud,'towel',0,0.85)).toBe(true);
  expect(mud.stage).toBe(2);
});

test('random clinic visits use nonoverlapping anchors and separate face ailments', () => {
  for(let i=0;i<75;i++) {
    const {spots} = randomVisit();
    const kinds = new Set(spots.map(s=>s.kind));
    expect([2,3]).toContain(kinds.size);
    expect(kinds.has('cold') && kinds.has('toothache')).toBe(false);
    expect(new Set(spots.map(s=>s.anchor)).size).toBe(spots.length);
    for (const kind of kinds) {
      const n = spots.filter(s => s.kind === kind).length;
      expect(n).toBeGreaterThanOrEqual(ailments[kind].min);
      expect(n).toBeLessThanOrEqual(ailments[kind].max);
    }
  }
});

test('new visit archives prior creation and keeps the first patient card', () => {
  const clinic = firstClinic();
  const kitty = clinic.visits.kitty;
  for (const spot of kitty.spots) spot.stage = ailments[spot.kind].steps.length;
  kitty.stickers = [{prop:'bow1',x:220,y:130,rotation:0}];
  expect(finish(clinic,'kitty')).toEqual({id:kitty.id,amount:5});
  const original = structuredClone(kitty);
  reset(clinic,'kitty');
  expect(clinic.visits.kitty.id).not.toBe(kitty.id);
  expect(clinic.archive.at(-1)).toEqual({animal:'kitty',visit:original});
  expect(clinic.cards.kitty).toEqual(original.stickers);
  expect(validVet(clinic)).toBe(true);
});
