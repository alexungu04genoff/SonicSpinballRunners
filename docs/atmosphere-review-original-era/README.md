# Cryptic Castle and Original Era atmosphere review

25 finished **drafts**, ready for visual approval. All remain manually selectable and disabled for random rotation. Each family retains Default at 40 proposed weight units and five alternates totaling 60. Default therefore still receives every random selection in these families.

[Open the comparison gallery](index.html) for the 25-row palette, effect-strength, weight and reference table, full-resolution frames, and motion previews.

| Zone | Six appearances | Reference credits |
| --- | --- | --- |
| Cryptic Castle | [Comparison](cryptic_castle/comparison.jpg) | [Sources](cryptic_castle/references/sources.md) |
| Meridian Garden | [Comparison](meridian_garden/comparison.jpg) | [Sources](meridian_garden/references/sources.md) |
| Prism Foundry | [Comparison](prism_foundry/comparison.jpg) | [Sources](prism_foundry/references/sources.md) |
| Amber Archive | [Comparison](amber_archive/comparison.jpg) | [Sources](amber_archive/references/sources.md) |
| Tapestry Heights | [Comparison](tapestry_heights/comparison.jpg) | [Sources](tapestry_heights/references/sources.md) |

## What changed after the checkpoint

Main `fda213d` was merged into the existing branch. The five updated Default value dictionaries are unchanged. The preservation audit also compares every other pre-existing main appearance, including disabled records; no existing appearance values were replaced.

All 25 drafts explicitly use smooth cast and contact shading (`shadow/levels=0`, `ssao/levels=0`). Each keeps its authored sun direction, color and shadow opacity. Contact gain, radius, contrast and cast blur vary by appearance. Brighter drafts received smaller ground-brightness, ambient-energy or sun-energy reductions, especially Windy Valley and Toy Kingdom. [Checkpoint/final floor crops](floor-readability.jpg) show the resulting texture, hardware-shadow and Ring contrast.

The checkpoint's narrowly scoped palette bindings are retained: castle sky ink, gate and lamps; garden instruments and flowers; foundry glass and metal; archive bone and minerals; workshop timber, rope and cloth. Existing geometry, textures, authored Acts and physical gameplay are unchanged.

All 30 main frames were recaptured after the lighting merge. The five review directories contain the original 1920 × 1200 PNGs, 11 extra court views, the Stormwoven lightning frame, and 25 silent MP4 previews. Existing source references remain separate.

## Motion and Stormwoven

[Tapestry motion previews](index.html#motion): Windy Valley leaves and cloud shadows, Kingdom Valley mist and shafts, Sky Rail leaves, Toy Kingdom paper, and Stormwoven rain/clouds/paper/lightning. [Stormwoven sequence](stormwoven-sequence.jpg) and [full-resolution flash](tapestry_heights/stormwoven-lightning.png) supplement the [12-second clip](tapestry_heights/stormwoven.mp4).

Motion uses the real weather timers and shader animation with the gameplay camera fixed and physics paused. The previews are 640 × 400 at 10 fps, approximately 3.6 seconds for ordinary weather and 12 seconds for lightning or slow color pulses. They demonstrate appearance, not game performance. Captures use the Dummy audio driver: the delayed thunder player's active state was verified, but audio balance was not listened to or recorded. The final lightning run defers PNG encoding until after recording so saving the evidence frame does not interrupt the flash preview.

## Low power verification

[Forward+ Low power comparisons](low-power.jpg) and [Mobile Low power comparisons](mobile.jpg) use each selected draft on its own baked Zone artwork, paired with the Desktop frame.

| Zone | Forward+ Low power | Mobile Low power (Vulkan) |
| --- | --- | --- |
| Cryptic Castle | [Night Palace](verification/low/cryptic_castle/night_palace.jpg) | [Mystic Mansion](verification/mobile/cryptic_castle/mystic_mansion.jpg) |
| Meridian Garden | [Sky Sanctuary](verification/low/meridian_garden/sky_sanctuary.jpg) | [Botanic Base](verification/mobile/meridian_garden/botanic_base.jpg) |
| Prism Foundry | [Crystal Egg](verification/low/prism_foundry/crystal_egg.jpg) | [Ultraviolet](verification/mobile/prism_foundry/ultraviolet.jpg) |
| Amber Archive | [Sandopolis](verification/low/amber_archive/sandopolis.jpg) | [Fossil Frost](verification/mobile/amber_archive/fossil_frost.jpg) |
| Tapestry Heights | [Toy Kingdom](verification/low/tapestry_heights/toy_kingdom.jpg), [Stormwoven](verification/low/tapestry_heights/stormwoven.jpg) | [Stormwoven](verification/mobile/tapestry_heights/stormwoven.jpg) |

The Low power preset uses 75% render scale, no MSAA, a 1024 shadow atlas, one cascade, FXAA and reduced SSAO sampling. Forward+ retains native SSAO; Mobile disables unsupported SSAO. The actual Mobile viewport scale and MSAA settings were asserted, as were the selected profile, theme and tone counts. These sampled appearances cover the bright floors, night palettes, mist/shafts, petals, snow, screen pulse and storm effects. No shader or script errors were reported by the final capture runs.

Natural lightning and delayed thunder-player activation were observed under all three profiles. Supplemental silent Stormwoven clips: [Low power](verification/low/tapestry_heights/stormwoven.mp4), [Mobile Low power](verification/mobile/tapestry_heights/stormwoven.mp4).

An earlier fullscreen Mobile Castle process stalled during shutdown after saving its evidence, with both D3D12 and Vulkan. Only the owned review processes were terminated. All five final Mobile runs exit cleanly after the harness restores windowed mode; direct fullscreen Mobile shutdown remains a separate follow-up, and no game or renderer shutdown code was changed.

## Checks and capture conditions

- Godot 4.7.2, RTX 4060, second display, production Retro effects `[2, 4, 3]`.
- Fresh single-Act bakes for all five themes, then the actual Prototype run on `data/acts/Experiments/atmosphere_review.tres`. Runtime logs confirm disk bakes, 39 loaded geometry pieces and zero generated pieces per family.
- Matched Wide Pinball camera over the scoring court for every main comparison; the extra views use the fourth court and Dramatic Pinball. Drafts are applied through the runtime atmosphere bindings on the same loaded physical scene.
- Desktop capture quality: Forward+/D3D12, 100% render scale, 2× MSAA, 4096 shadow atlas, four cascades, medium filter, FXAA and atmosphere-owned smooth shading. Device preferences were isolated under the review workspace.
- Registry regression: **451 checks, zero failures**. Color-range regression: **24 checks, zero failures**. Focused data audit: all 25 manual selections resolve, weights and disabled flags are correct, random picks remain Default, and every new draft has smooth tone settings. Every authored palette role resolves against its loaded artwork.
- A headless invocation of the rendering-only surface suite correctly rejected the missing graphical renderer. It is not counted as a passing suite; the focused graphical captures above provide this task's render coverage.
- All 27 MP4 files (25 main previews and two supplemental storm clips) decode successfully; gallery links resolve.
- [Verification receipts](verification.json) record the source hashes, settings, selected appearances, contact-shading state and motion observations. Full-resolution main frames and comparisons are committed alongside this report.

## Remaining visual issues and review limits

- Small gold Rings still lose contrast against cream/yellow floors in Sky Sanctuary, Sandopolis, Windy Valley and Toy Kingdom, particularly at thumbnail size or 75% scale. Floor exposure is reduced and contact shadows are clearer; this does not change the shared Ring material or size. Fast-ball playtesting remains necessary.
- Hang Castle and Night Palace remain related cool-stone looks. Lavender/grey versus brighter cyan, sky color and warm lamp accents separate them. Quartz Quadrant and Ultraviolet likewise share purple/blue accents; Ultraviolet's much darker floor and animated pulse provide the main separation.
- Stormwoven's brief flash softens Ring contrast. Its restrained existing thunder strength is retained; the sampled flash does not erase the floor or hardware silhouette. Rain and paper can still cross the ball's path.
- Mobile omits native SSAO, so props and terrain edges look less grounded than Forward+. Its 75% scale also softens fine patterns and Rings. Cast-shadow direction and the palette identities remain intact.
- The full-screen shafts and color-pulse effects are stylized overlays. They do not cast new physical shadows. Opal Sunrise uses the existing opaque painted glass rather than real iridescence; Sandopolis uses sparse ash as mineral dust. No new assets were introduced to imitate a reference literally.
- These are visual compatibility checks on a desktop GPU, not an integrated-GPU benchmark, Android certification or a gameplay-feel signoff. All drafts stay out of random rotation until Alex approves them.
