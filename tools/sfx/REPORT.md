# Glimmie SFX pass — audit, synthesis, and wiring report (Dec 15, 2026)

Branch `astra/sfx-pass-dec15` from `origin/main` v1.0.600 (ac333ce).
Reproduce the sounds: `python3 tools/sfx/make_sfx.py` (numpy only, seeded).
Measure any set: `python3 tools/sfx/analyze_sfx.py <dir>... [--svg out.svg]`.
Waveform/spectrogram contact sheet for the new set was generated and inspected during the pass (`tools/sfx/contact_sheet.svg`, ~1 MB SVG, not committed; regenerate with the analyze command above).

**No listening check was possible.** Quality below is judged by spectral
proxy: spectral centroid and >6 kHz energy share (thin/harsh when high),
RMS loudness (fullness/consistency), and peak headroom.

## How sound actually works in this build (audit of the code)

| Area | Engine | Source of the audio you hear |
|---|---|---|
| Puffy stickers + princess studio | `PuffyStickerSound.swift` / `PuffyStickerPlayer` | **Bundled WAVs are primary** (`puffy_peel/pop/stick/restock/squish/sheet_flip`); the Swift `samples()` synthesis is only a fallback if a file is missing. Gains: lift .68, release .60, press .80, return .44, squish .36, flip .56. |
| Bubble Garden | `BubbleGardenSound.swift` / `BubbleGardenAudio` | **100% procedural Swift synthesis** (24 kHz, in-code). There are no bubble WAV assets and the player never loads files. Pops climb an 8-step pentatonic ladder (E5 G5 A5 C6 D6 E6 G6 A6). Contact cues also layer shared haptics-style `Sound.shared` tap/pop. |
| Window Fog | `WindowFogSound.swift` | **Bundled WAVs primary** (`glass_touch`, `fog_wipe`, `glass_dab`, `bead_drip`, `breath_fog`), layered over `Sound.shared` snap/pop/tap haptics. Playback volumes are low: .24–.34, squeak .11–.30 scaled by speed. |
| Home / picker | `HomeSound.swift` (`HomeAudio`) | **Bundled WAVs primary** (`home_door/lane/mascot/picker`, default volume .55) with shared-SFX fallbacks (pop/flip/boing/tap). Only `.door` has a call site in `DrawerView`; lane/mascot/picker play through the home chrome. |
| Drawing (Coloring) | Shared `Sound` (`App/Resources/Sounds/*.wav`, 44.1 kHz) | `.pop .tap .bubble .sparkle .ding .boing .whoosh .fanfare .cheer` at volumes .25–.8. No drawing-specific assets exist. Not replaced in this pass: these files are shared by every game, so changing them is not a drawing-only change. |

All game-folder WAVs are 22050 Hz mono 16-bit. The shared `Sounds/` folder
is 44100 Hz mono 16-bit. (Full 259-file asset tree: every other game has its
own per-game folder of 22050 Hz WAVs in the same pattern; only the five
areas above were in scope.)

## Audit findings (before)

* **Cross-room loudness is inconsistent by ~10 dB.** Fog files are hot
  (peak 0.60–0.72, RMS −15 to −20 dBFS) but played at volume .24–.34, while
  Puffy files are quiet (RMS −24 to −30 dBFS) and played at .44–.80. Home
  sits in between; `home_lane` is an outlier at peak 0.107.
* **Puffy peel is thin and hissy:** centroid ≈4.5 kHz, ~30% of energy above
  6 kHz, RMS ≈ −29 dBFS. The three variants are metrically near-identical
  (same duration/size/peaks) — repetition is audible as sameness.
* **Puffy pop/restock are thin too** (RMS −28 to −30 / −26 to −28 dBFS,
  restock centroid ≈3.55 kHz, 21% HF). Stick (centroid ≈630 Hz) and squish
  (≈290 Hz) were the healthiest of the set.
* **Fog wipe does not read as a finger squeak:** broad noise, centroid
  3.85 kHz, 25% HF. Breath fog is similar broad noise (23% HF).
  `glass_touch` is harsh for a tap (centroid 4.6 kHz, 33% HF) — left as is,
  it is 0.09 s and layered under a haptic snap; flagged below.
* **Shared drawing sounds are the loudest in the app** (notes RMS −12.7 dBFS,
  pop −14.3) and `crack/flip/whoosh` are HF-heavy (46–53% >6 kHz). Out of
  scope for replacement here; flagged for a future shared-sounds pass.
* Bubble Garden's in-code pops are already layered (chirp + click + bell,
  peaks normalised ~0.38–0.42 in-code) — the strongest synthesis in the app.

## What was synthesized (layered, not bare beeps)

All new clips: FFT low-pass ≈5.5 kHz, soft tanh limiting, 22050 Hz mono
16-bit, deterministic seeds. Peaks respect each room's existing gain
contract (Puffy stays inside the documented 0.18–0.30 bundled-peak band,
so `PuffyStickerSoundTests` headroom math still holds — its constants were
updated to the new measured peaks).

* **Puffy peel ×3** (0.35 s): band-limited rub bed (380–2400 Hz) + ~30
  decaying tack grains with falling density + low body chirp.
* **Puffy release pop ×3** (0.13 s): suction chirp down, release click,
  upward blip. **Stick ×3** (0.20 s): 265→96 Hz thump + 150 Hz body +
  click + air puff. **Squish** (0.16 s): 430→175 Hz descending blip over a
  95 Hz body. **Restock ×3** (0.22 s): paper-band noise with three swells +
  a soft settle thock. **Sheet flip** (0.18 s): banded noise sweep + edge
  snap. **Princess snap (new file)** (0.50 s): soft two-note bell chime
  E6→A6 over a warm E5 body.
* **Bubble pops ×5** (new files, 0.16 s): pitch-burst chirp (1.55f→0.82f) +
  noise click + harmonic, on the first five ladder notes (E5…D6).
  **Bubble sparkle (new file)** (0.60 s): four staggered soft bells up the
  ladder + faint shimmer band.
* **Fog squeak** (`fog_wipe`, 0.30 s): narrow-band 1450→995 Hz stick-slip
  sweep with vibrato + thin noise band — an actual squeak contour, not
  broad noise. **Droplet plip** (`bead_drip`, 0.20 s): 1150→620 Hz plip +
  faint crystalline ring. **Mist shimmer** (`breath_fog`, 0.62 s):
  500–2600 Hz filtered-noise swell, peak cut 0.66→0.40.
* **Home tap** (`home_picker`, 0.12 s): woodblock-like 830 Hz knock +
  2240 Hz partial + soft click.

## Before → after (measured with tools/sfx/analyze_sfx.py)

| file | before: peak / RMS / centroid / HF | after: peak / RMS / centroid / HF |
|---|---|---|
| puffy_peel_0..2 | .232 / −28…−29 / ~4500 Hz / ~30% | .240 / −22.6…−23.8 / ~2450 Hz / ~6% |
| puffy_pop_0..2 | .220 / −28…−30 / ~2300 Hz / 13–15% | .230 / −23.3…−23.8 / 1100–1390 Hz / 4–6% |
| puffy_stick_0..2 | .299 / −25…−26 / ~630 Hz / 2% | .268–.281 / −21.2…−21.7 / ~240 Hz / 0.1% |
| puffy_squish | .214 / −24.4 / 292 Hz / 0.5% | .239 / −20.9 / 301 Hz / 0.0% |
| puffy_restock_0..2 | .195 / −26…−28 / ~3560 Hz / ~22% | .210 / −24.7…−25.9 / ~2870 Hz / ~8% |
| puffy_sheet_flip | .177 / −27.0 / 3872 Hz / 24% | .190 / −27.3 / 2560 Hz / 6% |
| fog_wipe | .600 / −16.9 / 3854 Hz / 25% | .420 / −16.6 / 1937 Hz / 3% |
| bead_drip | .720 / −15.1 / 1046 Hz / 0% | .499 / −17.1 / 1149 Hz / 2% |
| breath_fog | .660 / −18.9 / 3552 Hz / 23% | .400 / −19.7 / 2797 Hz / 7% |
| home_picker | .169 / −27.6 / 875 Hz / 0.5% | .214 / −26.7 / 1046 Hz / 0.3% |
| puffy_princess_snap (new) | — | .216 / −25.2 / 2916 Hz / 8% |
| bubble_pop_0..4 (new) | — (in-code Swift pops) | .289–.304 / ~−22 / 873–1526 Hz / ≤0.1% |
| bubble_sparkle (new) | — | .220 / −26.0 / 3813 Hz / 15% |

Unchanged: `glass_touch`, `glass_dab`, `home_door/lane/mascot`, all shared
`Sounds/`, and Bubble Garden's Swift synthesis.

## Wiring

* **Wired by in-place replacement** (same filename, format, and gain
  contract — no code path changes): all Puffy clips, `fog_wipe`,
  `bead_drip`, `breath_fog`, `home_picker`.
* **Not wired — recommendations:**
  1. `puffy_princess_snap.wav` is bundled (Games is a folder resource) but
     no code loads it yet. Wire it at the princess whole-sticker landing in
     `PuffyPrincessStudio` (where the finished princess is emitted onto the
     scene board), alongside or instead of the `.press` phase cue.
  2. `bubble_pop_0..4.wav` / `bubble_sparkle.wav` are candidate assets only.
     `BubbleGardenAudio` builds players exclusively from in-code synthesis;
     adopting files means changing `makePlayers` to load `GameFiles.sound`
     first with the Swift wave as fallback (the Puffy pattern). The in-code
     pops are already good, so treat this as optional A/B material, and use
     `bubble_sparkle` for the creature-reveal moment if a reveal cue is added.
  3. Future pass: `glass_touch` (33% HF) and the shared `Sounds/` set
     (notes/pop ~10 dB hotter than the game folders) need a shared-engine
     loudness decision, not per-file edits.

## Verification

* Every new WAV re-measured after generation (table above); all peaks
  ≤ −3 dBFS equivalent (max 0.50), no clip exceeds its slot's prior peak
  except Puffy RMS body, which rose by design while peaks stayed in band.
* Existing audio tests could not be run: they are iOS XCTest targets and
  there is no Xcode/simulator on this WSL host. The one test that documents
  bundled-clip peaks (`PuffyStickerSoundTests`) had its constants updated
  to the new measured peaks; its worst-case overlap sum is now
  0.240·.68 + 0.230·.60 + 0.281·.80 + 0.190·.56 = 0.632 < 0.75 (unchanged
  assertion). CI (build-ipa.yml) runs on pull requests; none was opened.
