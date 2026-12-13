# Glimmie scenes/stations failover

## Branch and checkpoints

- Verified through dot_to_pc. Git first-parent history shows PR #107 merged in `f2412d1c750d34549b373b0d732fba1a7a2e5a09`; revert `df04c19` is an ancestor. Before this branch was created the live remote was `a3eec5485a323dd996107e093d1afd8e490a50d6` (1.0.447), also containing the revert. Its only difference from `f2412d1` was `source.json`.
- **`astra/audit-fix-scenes-stations-post-revert`** is intentionally stacked on **`astra/audit-fix-character-shared@f15b65d`**, whose base is the PR #107 merge. This shares the actual fixes instead of duplicating them. Do not land it independently of the prerequisite lane. No merging, pushing, rebasing or resetting the original dirty checkout `astra/audit-fix-scenes-stations`; its checkpoint tip at handoff was `d4db1c5`.
- No coloring-mode files changed. No original uncommitted edits carried forward.

| Original checkpoint | Reconciled coverage after the revert |
|---|---|
| `9909df2`: drawer, direct Home, rails, no fading | Wholesale revert already restores these underlying routes. Stacked `2e0980c` adds the repeat-game picture; `c78ef0a` addresses shared contrast/real Home sizing. Did not resurrect deleted simplicity helpers. |
| `bed0af3`: P0 shared saves, purchases, resident safety, Bakery sales, local albums | Stacked `d53aead`, `7992fec` recover and protect saves and use atomic purchases; `fa1a084` preserves in-app photos and gates deliberate OS export. Scene `b753615` uses the no-eviction parts and extends identity/undo; `fbe3bf6` journals Bakery sales instead of reimplementing the pre-revert timing patch verbatim. |
| `20824bb`: Ice Cream | Draft/ticket model reused in stacked `d349531`, with a durable per-serve payout receipt instead of a second set of station files. Counter assistance in `05d6661`. |
| `76068e3`: Bakery tray/filling geometry | Seating/masks reused in `fbe3bf6`. The reverted picker has no pager: six visible fillings have separate targets and a geometry test instead of resurrecting a pager. |
| `1f1032d`: contrast/Home | Stacked shared adaptation in `c78ef0a`; scene placements dependent on the reverted layout were not replayed blindly. Native contrast/position review remains open. |
| `d4db1c5`: Tidy/reset/save/Salon payout | Actual placement algorithms reused/extended by `cebaade`, `dbbc720`, `208e89c`: specific-object assistance, saved Classic/Shuffled arrangements, preserved Unpacking stamp and undo. Scene `4927079` extends Salon auto-wall payout and cold recovery by stable visit receipt. Original checkpoint and dirty edits remain untouched. |

## Failover outcome

- **`fbe3bf6`**: Bakery presentation and counter geometry are separate from durable sales. Accepted real sales consume the ready order and journal the award before animation; showcase replays do not pay. Added BakeryTests for six target boundaries and persisted receipt.
- **`4927079`**: credit a styled Salon visit on capture or backed-up departure, only once per stable visit ID. Do not clear a pending receipt until Coins has persisted credit. Added SalonTests pending-credit cold-decode case.
- **`b753615`**: adding or hatching into a full Aquarium never evicts a resident. Resident IDs are optional for legacy saves, held decorations persist from their resting spot, and a deliberate return can be undone during the session. Added capacity and identity tests. A02's source-level identity/undo work is complete here; native crowded-tank and migration profiling remain unverified.
- Prior findings and exact per-ID status are in [the stacked checklist](2026-12-13-audit-fix-checklist.md). Across the stack: **25 implemented, three resolved by PR #107, 12 partial, one blocked on hardware profiling**. Of the failover request, no additional Tidy/save/payout coding is left on the old branch as the recommended handoff; reconciliation and native verification are outstanding. Native tests, resolving partial audit items and deciding whether to integrate the preserved dirty edits are left for Rico/rico21rod after quota reset.

## Verification and merge gate

Relevant host suite: storybook pipeline (10 passed, 1 skipped); static Swift diff parse and whitespace validation. Native Xcode/XCTest runs, live device screenshots, Photos authorization, VoiceOver/Switch Control, long-session performance, actual power loss/rollback and animated layout testing were not available on this host. Run both branches' added XCTest cases and the stacked checklist's device matrix. **Neither branch is ready to merge.** Land the shared prerequisite first only after those checks and the remaining decisions.
