# Quality Pass 4: completion evidence and exact file manifest

- Model selected: `gpt-6.3-astra`; branch `astra/native-aaa-quality4`.
- Audited base: `87c3b537d9815381b25f5ed819b1d934574e8ebb`; app/tests: `24597c86dee9079c79914f7cff4d3263502fdad0`; proof freeze: `d42af6962be831b0c48f43182ad4dc72fd5955db`.
- Scope: 13 source/test paths, 2 audio-proof paths, this manifest; 16 total. No bundled cue files replaced.

| Room | Gap fixed or disposition |
| --- | --- |
| Bakery | Guard delayed bite/terminal callbacks by current serving identity and clear it on cancellation; quieter single finish cue; calmer jar motion skipped under Reduce Motion. |
| Ice Cream | Existing distinct finish retained; no player or reward changes. |
| Pizza | Removed shared fanfare layered over the existing finish yay; gain 0.72. |
| Potion Lab | Existing rare-brew cork finish retained. Custom brew/landing paths can sound different; the fixture does not include them. |
| Fairies | Tea now has one distinct note and reduced visual counts; tea wish no longer repeats its own generic wish celebration. |
| Dress Up | Runway completion uses note4 in place of fanfare; outfit and completion rules unchanged. |
| Salon | Photo uses shutter without stacked shared sparkle; success chrome does not fade via transition. |
| Spa | Final towel does not trigger a second chime and mask-clearing shower; distinct towel chime retained. |
| Pet Vet | Lower healed gain with fewer decorative confetti/sparkles and no burst under Reduce Motion; no extra haptic. |
| Garden | One basket finish instead of layered completion audio; existing haptic retained and reduced-motion farmstand effects suppressed. |
| Aquarium | One quieter chime without layered sparkle; calm tank skips flip and burst while still completing. |

## Auditable evidence and limits

- WSL cached Swift 6 Docker: `python3 -B tools/verify_unpacking2_host.py` parsed 79 Swift files and passed **112/112 inherited portable tests**, no failures. The host suite has no Apple playback, renderer or haptic engine and does not run these station XCTest additions (Aquarium calm, Garden reduced motion, Spa mask retention). Windows Storybook **11/11** via `py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`; `git diff --check 87c3b53..d42af69` whitespace clean.
- WSL `python3 -B tools/render_quality4_audio_host.py --check`: source guards on Bakery terminal/current token and reduced-motion jar, plus one Pizza completion play; verifies eleven source cue files decode and peak below full scale at selected requested gains. These are static checks, not synthesized gameplay tests. Without `--check`, assembles the source comparison using ffmpeg plus Python standard library.
- WAV: `docs/art/proof/native-aaa-quality4/completion-cues-host.wav` 16.460s, mono 48 kHz signed PCM16, 1,580,196 bytes, SHA-256 `5d7e0e79ba96218ab3bf2d9235e282d70781ef6a24d17426079d3f647705989b`. Starts in seconds: Bakery .250; Ice Cream 1.800; Pizza 3.370; Potion Lab 5.020; Fairies 6.070; Dress Up 7.370; Salon 8.670; Spa 9.890; Pet Vet 11.840; Garden 13.470; Aquarium 14.770. Max rendered peak .599. Sequential isolated samples at source gain without normalization; this does not record live app playback, effects timing, mixer headroom, device ergonomics or haptics.
- Phone/iPad framing, seated props and nonfading controls were source-audited; no current Apple device or simulator capture. Do not treat static art or audio as viewport proof. Verify real safe areas, visible scene/cue alignment, coverage with Reduce Motion, audio/haptic/impact sync, stale callbacks during backgrounding/reopen, preserved creations and single payout on an actual build.

## Exact changed paths

```text
M	App/Sources/Games/Aquarium/AquariumSim.swift
M	App/Sources/Games/Bakery/BakeryGame.swift
M	App/Sources/Games/DressUp/DressUpView.swift
M	App/Sources/Games/Fairies/FairiesSim.swift
M	App/Sources/Games/Garden/GardenGame.swift
M	App/Sources/Games/Garden/GardenSim.swift
M	App/Sources/Games/PetVet/PetVetExam.swift
M	App/Sources/Games/Pizza/PizzaSim.swift
M	App/Sources/Games/Salon/SalonGame.swift
M	App/Sources/Games/Spa/SpaSim.swift
M	Tests/AquariumTests.swift
M	Tests/GardenTests.swift
M	Tests/SpaTests.swift
A	docs/art/audits/2026-12-14-native-aaa-quality4-manifest.md
A	docs/art/proof/native-aaa-quality4/completion-cues-host.wav
A	tools/render_quality4_audio_host.py
```
