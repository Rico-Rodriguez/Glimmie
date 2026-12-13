# Glimmie • Sunlit Storybook

A local PixiJS 8 PWA with 14 games and 40 playable activities. The original web/pet-vet directory is retained so the book can use the prototype's saved visit on the same browser origin. See [the game inventory](INVENTORY.md) for activities and checkpoint commits.

## Run the book

From this branch's root, use Node 22.12+ and npm:

```sh
cd web/pet-vet
npm ci
npm run build
npm run preview
```

Visit **http://127.0.0.1:5173/**. Press Ctrl+C to stop the server. Use the same browser profile, hostname and port to resume. If an older prototype worker is still installed, open the site online and close all previous demo tabs before reopening. Do not clear site data to update.

The production build generates optimized backgrounds and the bunny from the checked-out Storybook source art. Keep the repository structure intact until the build finishes. The resulting dist/ is self-contained; serve it at the root of a secure origin. There are no third-party game services, remote fonts or accounts.

## Install and play offline

On a Chromium desktop, use the browser install action if available. Wait for **☰ → Grown-ups → Ready offline** before disconnecting. Reopen the same URL after the first complete install. A failed new precache does not replace an active worker. The Vite development server is not the PWA test surface.

For iPhone/iPad installation, host the built dist/ at an HTTPS origin that the device can reach. A desktop's loopback URL is not reachable from a phone. Open Safari and use Share → Add to Home Screen. Open the installed copy online at least once. Browser tabs and an installed app can have separate storage, so install before playing or make a backup first. No public hosting, signing or distribution is required by the local build.

## Play and keep creations

- Pick a game card. Arrows turn pages of up to four cards. A play mark indicates unfinished work. Home leaves a room; Back returns to its activity picker when present.
- Tap the outlined choice, drag a choice to the scene, or tap the scene to apply the suggested action. Tab and Enter/Space do the same without gestures. Undo reverses the latest uncommitted step. Reduced motion replaces pulses with static outlines. The drawer contains the sound control.
- A finished creation remains available under **☰ → My creations**. Replay starts a new run without modifying the old one. Completing a game earns five play coins per run, except Treasure Shop: the heart is free and a paid charm costs five once. These coins have no monetary value.
- Dress Up and Salon use a single-use grown-up question before each PNG export. A download request is not confirmation of a write to the Photos library. Open Downloads and use the device's Save Image action as appropriate.
- IndexedDB keeps a validated snapshot and a duplicate of the latest acknowledged revision. Balance, ownership, receipt and selections commit together. A failed write blocks acknowledgement. A damaged record is not treated as a fresh start. Ask a grown-up to recover a valid mirror or restore a file. A browser clearing its entire site storage cannot be recovered without an external backup.
- Grown-ups can export JSON via the drawer. Restoring a file replaces the active snapshot rather than adding balances. Export the current book first. There is no cloud/native synchronization. An origin with the original Pet Vet visit but no world snapshot migrates the old visit once.

## Reproduce checks

Stop the preview server, keep the just-built dist/, then run `npm test`. Playwright uses the standard Windows Chrome installation if present. Otherwise run `npx playwright install chromium` first. Tests start their own local preview. For new tracked evidence, set the environment variable GLIMMIE_PROOF to 1 before running the proof test. Ordinary runs write captures only under test-results/.

The automated target is desktop Chromium with touch-sized viewports, not physical Safari or a child play study. Check real-device installation, storage pressure, thermal performance, app interruption, Switch Control, VoiceOver and physical alignment before release.
