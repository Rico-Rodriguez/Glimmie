# Glimmie · Pet Vet

A local-only PixiJS 8 clinic built from Glimmie's own Pet Vet storybook paths and exam plate. From the root of this prototype worktree, with Node 22.12+ and npm:

```sh
cd web/pet-vet
npm ci
npm run build
npm run preview
```

Open **http://127.0.0.1:5173/**. Stop with Ctrl+C. The first build generates the room art from the checked-out game sources; no CDNs are used. Do not open index.html as a file. Always use the same browser profile, hostname and port to resume. Wait for **Home → Ready offline** before testing offline reloads.

Tap the outlined tool or tap the marked paw, or drag the tool onto it. Swab first, bandage second. The two hearts fill in order. The completed visit stays completed through reloads. Home → New visit is the explicit way to start another eligible visit. Keyboard: Tab, then Enter or Space; no drag, sound or text required. Reduced motion keeps a static cue.

The visit, receipt and balance are committed together in IndexedDB. Failures block play instead of creating a fresh save. Browser storage may be cleared, private sessions may be temporary, and installed copies may not share saves. Use Home → Grown-ups to export and restore a JSON backup. Restore replaces the snapshot; it never adds balances. Play coins have no cash value. This is not a native-save importer.

## Tests

Stop any server on port 5173. After building, run `npm test`. Tests launch their own production preview and use Windows Chrome at the standard installation path if present. Else install Chromium first with `npx playwright install chromium`. Captures land in `test-results/`.

The automated checks use Chromium, not physical Safari, VoiceOver/Switch Control or a hardware durability test. The plan's real-device performance, install/backup, force-quit and child usability gates remain separate from this local prototype.
