# Glimmie scenes/stations failover

## Branch and checkpoints

- Verified through dot_to_pc. Git first-parent history shows PR #107 merged in `f2412d1c750d34549b373b0d732fba1a7a2e5a09`; revert `df04c19` is an ancestor. Before this branch was created the live remote was `a3eec5485a323dd996107e093d1afd8e490a50d6` (1.0.447), also containing the revert. Its only difference from `f2412d1` was `source.json`.
- **`astra/audit-fix-scenes-stations-post-revert`** is intentionally stacked on **`astra/audit-fix-character-shared@7403f50`**, rebased onto `a3eec54` after PR #107. This shares the actual fixes instead of duplicating them. Do not land it independently of the prerequisite lane. No merging, pushing, rebasing or resetting the original dirty checkout `astra/audit-fix-scenes-stations`; its checkpoint tip at handoff was `d4db1c5`.
- No coloring-mode files changed. No original uncommitted edits carried forward.

| Original checkpoint | Reconciled coverage after the revert |
|---|---|
| `9909df2`: drawer, direct Home, rails, no fading | Wholesale revert already restores these underlying routes. Stacked `182d42f` adds the repeat-game picture; `9869110, 1d8922d` addresses shared contrast/real Home sizing. Did not resurrect deleted simplicity helpers. |
| `bed0af3`: P0 shared saves, purchases, resident safety, Bakery sales, local albums | Stacked `5786e94`, `db0f702` recover and protect saves and use atomic purchases; `8b7ff5e` preserves in-app photos and gates deliberate OS export. Scene `7cfeebe` uses the no-eviction parts and extends identity/undo; `acdd646` journals Bakery sales instead of reimplementing the pre-revert timing patch verbatim. |
| `20824bb`: Ice Cream | Draft/ticket model reused in stacked `6d866ce`, with a durable per-serve payout receipt instead of a second set of station files. Counter assistance in `405303f`. |
| `76068e3`: Bakery tray/filling geometry | Seating/masks reused in `acdd646`. The reverted picker has no pager: six visible fillings have separate targets and a geometry test instead of resurrecting a pager. |
| `1f1032d`: contrast/Home | Stacked shared adaptation in `9869110, 1d8922d`; scene placements dependent on the reverted layout were not replayed blindly. Native contrast/position review remains open. |
| `d4db1c5`: Tidy/reset/save/Salon payout | Actual placement algorithms reused/extended by `566a9e1`, `d11dde4`, `806a80a`: specific-object assistance, saved Classic/Shuffled arrangements, preserved Unpacking stamp and undo. Scene `bf643a1` extends Salon auto-wall payout and cold recovery by stable visit receipt. Original checkpoint and dirty edits remain untouched. |

## Failover outcome

- **`acdd646`**: Bakery presentation and counter geometry are separate from durable sales. Accepted real sales consume the ready order and journal the award before animation; showcase replays do not pay. Added BakeryTests for six target boundaries and persisted receipt.
- **`bf643a1`**: credit a styled Salon visit on capture or backed-up departure, only once per stable visit ID. Do not clear a pending receipt until Coins has persisted credit. Added SalonTests pending-credit cold-decode case.
- **`7cfeebe`**: adding or hatching into a full Aquarium never evicts a resident. Resident IDs are optional for legacy saves, held decorations persist from their resting spot, and a deliberate return can be undone during the session. Added capacity and identity tests. A02's source-level identity/undo work is complete here; native crowded-tank and migration profiling remain unverified.
- [Stacked checklist](2026-12-13-audit-fix-checklist.md): 37 implemented in source, three resolved by PR #107, X05 blocked on hardware profiling. A01 (`cbb96bb`) adds guided focus, accessible hatch and calm mode. All 12 prior partials require native acceptance, not another replay of the original dirty edits.

## Verification and merge gate

Relevant host suite: storybook pipeline (11 passed, 0 skipped); static Swift diff parse and whitespace validation. Native Xcode/XCTest runs, live device screenshots, Photos authorization, VoiceOver/Switch Control, long-session performance, actual power loss/rollback and animated layout testing were not available on this host. Run both branches' added XCTest cases and the stacked checklist's device matrix. **Neither branch is ready to merge.** Land the shared prerequisite first only after those checks pass.
