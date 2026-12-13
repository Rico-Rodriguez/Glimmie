# Glimmie browser port decision and prototype

Status: decision checkpoint. Baseline: post-PR107 main `a3eec5485a323dd996107e093d1afd8e490a50d6` (Glimmie 1.0.447).

Prototype one complete care appointment with PixiJS 8 on WebGL, TypeScript rules, and semantic HTML controls. Keep the native app; this is a test of whether a touch-first, offline-first second distribution can preserve Glimmie's feel and save safety. Do not port the whole library or require any account, purchase, or internet connection after setup. Budget physical iPad and phone testing before making a port commitment.

Decision gates: a child can act without reading, a saved appointment can resume offline, a completion never pays twice or disappears silently, and the weakest supported hardware stays responsive after 15 minutes. Add runtime comparison, delivery phases, and measurable go/no-go thresholds in the next checkpoint.
