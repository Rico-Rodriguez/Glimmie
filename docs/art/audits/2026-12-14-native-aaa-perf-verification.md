# Native performance verification

Model: GPT-6.3 Astra (`gpt-6.3-astra`). Branch: `astra/native-aaa-perf`. Base: `b4e8b19c02e78a007a76e4c8a4015d0271a0ed23`. Reviewed source: `ab13c29efcb0307e872d64ba94fdbd38e774a14d`. Exact path inventory is in [the manifest](2026-12-14-native-aaa-perf-manifest.md).

**Evidence is source and host only.** Windows/WSL x86_64 had no usable Swift/Xcode; no attached Mac, Apple simulator or physical iPhone/iPad. No runtime trace, release-build profile, native XCTest or screenshots. No device measurements or benchmark percentage are claimed.

## Reproduction

```sh
python -B tools/verify_native_access.py --revision ab13c29efcb0307e872d64ba94fdbd38e774a14d --parse
python -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline
git diff --check b4e8b19c02e78a007a76e4c8a4015d0271a0ed23 ab13c29efcb0307e872d64ba94fdbd38e774a14d
```

- Windows Python 3.10: Storybook pipeline 11/11, no skips. Whitespace check passed on the reviewed diff.
- Host verifier exits 0, 185 Swift sources including 38 XCTest sources; 38 inherited structural diagnostics in the same seven files, no count increase relative to the verifier's de97061 reference. Tree-sitter marker comparison is not Swift compilation and does not establish correctness of UIKit, SwiftUI or actor isolation.
- The Swift test additions cover thumbnail variants and atlas ordering, stable Ice Cream particle compaction, Tidy depth after pickup and Potion failed/successful repeated snapshots; source reviewed, not executed.

## Source disposition

| Area | What changed | Still open |
|---|---|---|
| Decode and retention | Shared artwork cache distinguishes full-resolution and requested thumbnail variants, downsampling via ImageIO and costing decoded row bytes. Dress Up backgrounds now use an advisory 4-image / 32 MiB cache; sprite atlases retain advisory 80 / 128 MiB per consumer, not a hard global/process cap. Salon and Spa reuse immutable layer ordering. | Full-size art stays full-size; synchronous cache misses, render/upload hitch, system eviction, decode fidelity, export fidelity and actual resident memory are unmeasured. |
| Crowded rooms | Aquarium shares particle coefficients within a step and skips empty particle steps; Garden reuses bloom index storage and counts living butterflies without a transient filter. Interaction and save algorithms remain in place. | Not a measured FPS, RAM, energy, particle budget or sustained crowd result. Garden still conditionally filters free perches. |
| View-body work | Storybook computes visible parts outside sway ticks. Tidy maintains draw order at launch/pickup. Bakery tracks frosting marks rather than rescanning. Shop caches ordered shelf on entry and the album caches game pages. | No SwiftUI recomputation trace. Verify sort ties, restore/undo, moving and held pieces, camera framing and shop focus. |
| Timers and animations | Storybook sway pauses inactive; Pizza hearts now follow state notification instead of 4 Hz polling. Ice Cream compacts particles in stable order. | Not a global timer purge. Check ambient semantics, lifecycle and eased timing. |
| Launch to first act | Audio preparation coalesces overlapping request sequences and skips known-missing assets. | First paint and first accepted input not measured. No claim that all asset decode moved off main or that cache warmup guarantees responsiveness. |
| Persistence | Potion skips exactly equal snapshots only after a successful write and still reconciles awards; Pet Vet stops publishing continuous progress to parent, keeping durable boundaries. Shared save ordering and backups were not replaced with blanket batching. | No measured write count across full play; physical kill, disk pressure and background timing remain open. |

## Durability review

- Pet Vet renders and exposes semantic targets from the exam's local `visit`. A completed treatment step checkpoints; ordinary drag end mirrors changed progress into the clinic and stores it. Inactive/disappear calls `save()` which mirrors visit and calls `setStickers` (stores). The separate final healing path remains. Abrupt kill during an active gesture can drop work since last checkpoint; live per-tick publication was not a per-tick durable write.
- Pizza creates persistent stars, hearts and pending UUID together at first serve, rolls back on failure, then reconciles once by receipt. The direct last-slice fallback is demo-only. State notifications refresh the badge; neither the badge nor the polling removal grants a payout. Verify failed writer and restore where a pending receipt outlives the process.
- Potion equality includes stored creations, wish and pending payment/find values. It records the comparison baseline only after writer success. Reconciliation still attempts independent sticker/wallet checkpoint even after an identical room-save skip. Test coverage includes writer failure, identical retry, and later changed heat. XCTest did not run. No global recombination of `GameStorage` queues, wallet or album writes; the prior ACCESS limitations still apply.

## Apple-device acceptance (not run)

Compare Release builds from the base and source tip on the same supported iPad and iPhone, with the same OS, brightness, refresh rate, thermal state and disposable save fixture. Do at least 10 cold launches per build and keep individual results, medians and tails; distinguish process-cold from install-cold or first asset cache miss. Time user-perceived first accepted input, not merely the first drawn frame. Record both empty and crowded Aquarium and Garden with synchronized touch video, then repeat a fixed 15-minute play/leave/reenter loop under Time Profiler, Allocations/VM Tracker, SwiftUI and Animation Hitches. Capture per-phase input latency, main-thread stalls and frame-time tails, actual cache/decoded byte estimates vs process memory, pressure and post-exit plateau, active vs parked timer wakeups, and performed save/encode/write counts. Note probe overhead. A nominal 60 Hz frame interval is 16.7 ms; this is a reference, not measured throughput.

Confirm equivalent visual sharpness at phone and iPad scale, full-size export where applicable, no missing art on rapid transitions/pressure, no delayed interaction while caches warm, and no hidden-room simulation regressions. Run the existing ACCESS fault matrix against the new save path: failed writer, clean/dirty foreground, lifecycle flush, immediate kill, duplicate reward receipt, valid backup after corrupted primary, and new save after reentry. Compare protected creations and receipt totals before and after two cold relaunches. Explicitly separate committed saves from unsaved transient edits. XCTest and device runs are unverified here.
