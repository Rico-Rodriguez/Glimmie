# Glimmie • browser-real

Fourteen real room routes are registered (coloring excluded). This is a partial port, not a parity claim. See [status and visual checks](PARITY.md) and [Bakery details](BAKERY-PARITY.md). The old prototype files and pictures outside proof/real are not evidence for this version.

## Local production build

From the repository root on astra/browser-real, with Node 22.12+ and the repository's native assets present:

```sh
cd web/pet-vet
npm ci
npm run build
npx vite preview --host 127.0.0.1 --port 5180 --strictPort
```

Open http://127.0.0.1:5180/ in a modern browser. Use this same origin to resume. The port avoids the earlier prototype's service worker. Preview, not the development server, is the offline build. Let the worker finish installing while connected before going offline. Use the browser's installation control where supported. A separate device requires secure hosting; this command intentionally listens only on loopback.

For the local Windows worktree, start in `C:\Users\rico2\Glimmie\build\browser-real\web\pet-vet` and skip the cd above. Use the left and right drawer arrows to reach all rooms.

[Contact sheet](proof/real/contact.jpg) · [Per-room shots](proof/real/WEB-EVIDENCE.md) · [Historical vs. browser](proof/real/VISUAL-QA.md)

## Tests

In this package after building, with port 5173 free:

```sh
npx playwright install chromium
npm test
```

The real-* Playwright specs launch production preview. For a separate component harness with a substitute save adapter, run `node tests/bakery-local.mjs`. It is not the ledger test. To regenerate tracked comparison images, set GLIMMIE_PROOF=1 and run `npx playwright test tests/real-parity.spec.js --workers=1` from a checkout with the historical comparator revision available.

## Saves

This origin's IndexedDB, not iCloud or a native import, stores the rooms, purchases, discovery history and the coin ledger. Keep a grown-up backup before clearing browser data, changing ports or moving devices. The local mirror shares the browser's storage quota and cannot survive site-wide erasure. Opening the old prototype does not continue these visits.
