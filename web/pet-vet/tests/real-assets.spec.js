import { test, expect } from '@playwright/test';
import { readFile, readdir } from 'node:fs/promises';
import sharp from 'sharp';

const source = '../../App/Resources/Games/';
const room = 'dist/room/';
const json = async name => JSON.parse(await readFile(name,'utf8'));
async function art(path) {
  const info = await sharp(room + path).metadata();
  if (!info.width || !info.height) throw Error('Invalid art: ' + path);
}

test('build contains all native Pet Vet entries, patient layers, plates and anchors', async () => {
  const manifest = await json(source + 'Storybook/storybook-petvet.json');
  const metadata = await json(room + 'pet-vet/metadata.json');
  expect(metadata.order).toEqual(manifest.order);
  expect(metadata.anchors).toEqual(manifest.anchors);
  expect(metadata.toolOrder).toEqual(manifest.toolOrder);
  expect(Object.keys(metadata.items).sort()).toEqual(Object.keys(manifest.items).sort());
  expect(Object.keys(manifest.items)).toHaveLength(98);
  for(const key of Object.keys(manifest.items)) {
    const name = key.replace(':','-');
    const variants = key.startsWith('patient:') ? ['-p','-sad','-happy'] : [''];
    for (const suffix of variants) await art('pet-vet/' + name + suffix + '.webp');
  }
  for(const id of Object.keys(manifest.plates)) await art('pet-vet/' + id + '.png');
});

test('build contains all native Bakery symbols, both plates and eight layered customer sets', async () => {
  const manifest = await json(source + 'Storybook/storybook-bakery.json');
  const atlas = await json(source + 'Bakery/sprites/atlas.json');
  const svg = await readFile(room + 'bakery-real/art.svg','utf8');
  const made = [...svg.matchAll(/<symbol id="([^"]+)"/g)].map(m=>m[1]);
  expect(made.sort()).toEqual(Object.keys(manifest.items).sort());
  expect(made).toHaveLength(125);
  expect(atlas.sprites).toHaveLength(8);
  for(const id of Object.keys(manifest.plates)) await art('bakery-real/' + id + '.webp');
  for(const {id} of atlas.sprites) {
    for(const pose of ['base','face_idle','face_chew','face_star','face_happy_open','face_blink']) {
      await art('bakery-real/' + id + '-' + pose + '.webp');
    }
  }
});

test('36 native sound files ship byte-for-byte; this does not assert every playback trigger', async () => {
  for(const [folder, destination, count] of [['PetVet','pet-vet',17],['Bakery','bakery',19]]) {
    const wav = (await readdir(source + folder)).filter(f => f.endsWith('.wav'));
    expect(wav).toHaveLength(count);
    for (const file of wav) {
      const original = await readFile(source + folder + '/' + file);
      expect(original.subarray(0,4).toString()).toBe('RIFF');
      expect(original.equals(await readFile(room + destination + '/' + file)),file).toBe(true);
    }
  }
});
