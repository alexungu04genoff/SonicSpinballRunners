# Type and Team milestone integration

Integrated `codex/character-types-and-teams` (`bf625a8`) with main `dcb27f3`, which already includes the completed environment consolidation and Compatibility lighting correction. The only merge conflict was `PROJECT_BRAIN.md`; both parents' development history is retained. No production code changes beyond the accepted character branch were required.

## Preservation

The [preservation receipt](preservation.json) compares Git objects against the main parent and checks the working copies of all 59 tracked Act resources/sidecars. It confirms:

- All authored Acts and sidecars are unchanged.
- All 17 Zone catalogs and 149 appearances retain their exact contents, including selection flags, weights, palettes and lighting.
- Zone assets, theme/decor code, atmosphere code, rendering helpers, the shared Endless runtime and project settings are unchanged. The completed Forward+/Compatibility correction is preserved verbatim.
- The Buddy implementation is unchanged. Focused scoring and real draft/transfer tests verify independent Team and Buddy additions, retained builds, and existing reset behavior.
- Every nonblank line from both parents' project brain remains in order. Environment consolidation, Original Era work, Compatibility findings and Type/Team decisions all remain available.

The character branch's shared Type profiles, seven Team resources, selection copy and telemetry v6 are retained. The roster remains ten characters. Passive percentages and gameplay feel remain subject to the implementation report's balance review.

## Focused verification

Godot 4.7.2, isolated user preferences, isolated integration checkout. Headless checks use their existing fixtures. The graphical selection check launches on non-primary screen 0 and its image was inspected. No authored Acts or production bake libraries were rewritten.

| Check on merged source | Checks | Result |
| --- | ---: | --- |
| Character Types and Teams | 273 | Passed |
| Character Team runtime, with `--no-bakes` | 57 | Passed |
| Scorecraft | 29 | Passed |
| Adventure Buddies | 73 | Passed |
| Economy V1 integration | 44 | Passed |
| Run telemetry | 14 | Passed |
| Telemetry evidence | 31 | Passed |
| Shared character types | 55 | Passed |
| Physics | 24 | Passed |
| Atmosphere catalogs, selection and weighting | 451 | Passed |
| Rendered selection card/tooltips for all ten characters | 10 | Passed |

These are **1,061 passing checks**. The runtime case covers selection, score wiring, virtual Ring exclusion, pause, retry, fresh runs, charge, combo duration, archives, mandatory Buddy drafts, three-Act transfers and separate Act/run contribution ledgers. [Logs](checks/) and the [verification receipt](verification.json) record this integration run; earlier branch verification is not counted again.

![Merged Type and Team selection](selection.png)

## Outstanding failures classified against main

### Enemy editor gestures: reproduced before and after the merge

The full `enemy_regression.gd` completes 88 checks with the **same six editor assertions** failing on main `dcb27f3` and the merged tree. They concern endpoint resizing, redo, Ctrl+Shift patrol editing and a dependent duplicate result. This isolated headless baseline exposes more related assertions than the one recorded in the branch report. The remaining 82 checks, including enemy scoring and Specials, pass on both revisions.

The error sets match exactly; the editor implementation is byte-identical to main and the feature changes to this test concern Team-inclusive scoring. This is an existing editor/test-input issue, not a merge regression. Its deeper input-handling cause is outside this integration; no editor refactor or assertion relaxation was made.

### Loop Workshop: missing local fixtures, identical on both revisions

Both revisions complete two startup checks with two failures. The disk-only Prototype fixture lacks a current Green Hill recipe for the unchanged Loop Workshop Act. The streaming half also references the absent generated `test-results/loop-dev/comparison.tres`. These produce identical startup errors on both revisions. The test does not reach its Loop traversal assertions, so those are not reported as passing. The missing comparison is a generated test fixture, not an authored Act removed by this merge.

### Six-Act Prototype menu: existing bake-readiness gate

A bounded, read-only [menu probe](diagnostics/menu_readiness.gd) runs on both revisions with the legacy test's two themes and `--no-bakes`. Both report the same disabled Play button and stale/missing `Clover Scoop.tres / green hill` data. `run_setup_menu.gd` validates production bakes before enabling Play; `--no-bakes` selects authoring construction in the runtime and does not bypass this menu gate. That explains why the previous six-Act test waited at the menu.

The full six-Act run, bake-dependent budget/score-feedback scenarios and Loop capture were not repeated or claimed as passing. Their prerequisites would require a wider bake pass. Existing receipt-based totals in the six-Act test still distinguish normal scoring from additive contributions. The focused three-Act runtime test exercises the affected lifecycle and Buddy/Team accounting directly without weakening the production menu gate.

### Initial Team runtime invocation: resolved

The first integration invocation omitted `--no-bakes`. Its single-Act checks ran, but its generated three-Act phase requested an absent `green_hill:1` disk recipe and stopped at 37 checks with one failure. Rerunning the unmodified test with its required source-construction flag passed all 57 checks. This was an invocation issue, not a gameplay defect. Both logs are retained with distinct labels.

No new affected-system regression was found. Existing fixture/editor limitations remain explicit; they were not hidden by skipping assertions or changing authored content.

## Reproduction

Run the headless suites with Godot's `--headless --path <checkout> --script res://tests/<suite>_regression.gd`. For `character_team_runtime_regression.gd`, append **`-- --no-bakes`** to exercise its generated three-Act authoring fixtures.

For the selection-only check, use a real renderer, choose the non-primary monitor at launch, and append `-- --selection-only`. The tested window was 1440×1000 on screen 0. See the [implementation report](../CHARACTER_TYPES_AND_TEAMS.md) for the architecture and remaining balance questions.
