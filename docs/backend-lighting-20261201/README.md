# Compatibility lighting response investigation

Godot **4.7.2 stable, ed1daf0bf**, NVIDIA RTX 4060, driver 616.64. Starting source: `fda213d`. Work is isolated on `codex/compatibility-lighting`; no authored Acts, atmosphere catalogs, palettes, Retro presets or graphics defaults are changed.

## Root causes, established before correction

The [original backend gallery](../lighting-consistency-20261201/backend-check.jpg) is reproducible with matched graphics settings. The gallery used desktop Forward+ versus the automatic low-power Compatibility profile. Fresh captures remove that confound: both backends use 4× MSAA, 100% scale, the same actual baked Prototype, Atmosphere Review Act, served Sonic, Wide Pinball camera and frozen weather at four seconds. The production N64/VHS/CRT stack and a separate Retro-off view are both captured. Every run verifies real disk Act/theme loading, zero fallback builds and current source fingerprints. The windows launch on the non-primary monitor (Godot screen 0, position `(0, 0)`, primary screen 1).

### Shadowed lighting is added in the wrong domain

Godot's Compatibility renderer converts surface output to linear, computes lighting, then separately converts its base and shadowed-light contributions back to sRGB **before adding them**. Forward+ adds the light in linear HDR before the final transfer. This is not a missing `source_color` hint or a global exposure mismatch. See the [versioned engine scene shader](https://github.com/godotengine/godot/blob/4.7.2-stable/drivers/gles3/shaders/scene.glsl), particularly its “Convert colors to linear”, “BASE_PASS” and “ADDITIVE LIGHTING PASS” sections, and the [renderer setup](https://github.com/godotengine/godot/blob/4.7.2-stable/drivers/gles3/rasterizer_scene_gles3.cpp). Godot also documents the [sRGB additive-light limitation](https://docs.godotengine.org/en/4.5/engine_details/architecture/internal_rendering_architecture.html#compatibility).

A neutral, matte 0.5-sRGB plate with white ambient energy 0.3 and key energy 0.65 produces:

| Probe | Forward+ | Compatibility before |
| --- | ---: | ---: |
| Ambient only | 0.282 | 0.282 |
| Key only | 0.408 | 0.408 |
| Both, no shadow pass | 0.486 | 0.490 |
| Both, shadow pass enabled | 0.486 | 0.690 |
| Unshaded source-color identity | 0.498 | 0.502 |

The [standalone engine probe](probe/probe.gd) and its [Forward+](probe/forward_plus/probe.json) / [Compatibility](probe/gl_compatibility/probe.json) outputs are retained independently of the corrected game shaders.

These are displayed red-channel values, not linear luminance. Merely enabling the shadowed-light path brightens even an **unoccluded** plate. Live Prototype ablations show the same effect. With Retro off, the VIP court mean drops from 0.759 to 0.575 when shadows are disabled; the corresponding Forward+ change is only 0.620 to 0.626. Ice and Aquarium show the same disproportionate change. Disabling cast shadows is diagnostic, not the fix.

### Shared atmosphere math ran in two different color spaces

Forward+ supplies `source_color` textures/uniforms to the spatial shader in linear space. Compatibility supplies sRGB inputs and decodes `ALBEDO`/`EMISSION` after `fragment()`. The shared HSV range and brightness code previously operated directly on those different inputs.

For example, the same 0.5-sRGB color multiplied by 0.35 becomes approximately 0.303 on Forward+ but 0.175 on Compatibility before lighting. Hue-range membership and desaturation also differ. Final Fortress uses substantial blue/aqua desaturation and 0.35/0.32 range brightness, so it remains too dark even without the shadow-pass overbrightness. Removing its shader transforms increases the Retro-off court mean from 0.133 to 0.372 on Compatibility, versus 0.252 to 0.333 on Forward+.

### Spatial weather and directional haze blend in sRGB

The surface weather shader's dark paint constants describe linear colors. Compatibility interpreted them as sRGB and then blended transparent overlays in its sRGB framebuffer. This compounded the darkness. Final Fortress's Retro-off court mean changes from 0.133 to 0.197 when surface weather is hidden; Forward+ changes only from 0.252 to 0.271. The first two corrections alone improved Fortress to 0.184 in production Retro but left a clear residual. Correcting the shared overlay response raises it to 0.253, near the 0.267 reference.

## Other suspects checked

- **Tone mapping and exposure:** all four appearances use Linear tone mapping. The recorded exposures match across backends. Setting exposure to 1.0 does not remove either failure. No tone curve or exposure is retuned.
- **Emission:** material emission energy can also differ when multiplied before Compatibility's transfer. It is not the bright-floor cause here. Turning atmosphere emission off changes the VIP court mean by less than 0.001; Fortress's floor has no material emission. No global emission multiplier is changed.
- **Glow:** native glow differs between backends, but disabling it barely changes these court measurements. No Forward+ glow, SSAO or HDR emulation is added.
- **Retro/compositing:** the disparity is already present with Retro off. Both compositors report `use_hdr_2d=false`; their existing LDR dither, VHS and CRT paths do not apply an extra backend-specific gamma conversion. CRT spill can amplify an already clipped input. Retro code and settings are unchanged.
- **SSAO:** disabling Forward+ SSAO changes contact detail, but is much too small to explain the large brightness errors. Compatibility retains its supported shadow/contact behavior.

## Central correction

1. The shared atmosphere operation converts Compatibility input to linear, applies the existing authored transform, then returns sRGB. Neutral transforms retain their fast identity path. Forward+/Mobile compile the original arithmetic.
2. The gameplay's shadowed directional key is normalized from the **current interpolated** ambient color, ambient energy, exposure, sun color, sun energy and elevation. At a fixed linear reference albedo of 0.5, it solves `sRGB(ambient) + sRGB(corrected_key) = sRGB(ambient + authored_key)` per channel. This runs only when lighting changes. It preserves ambient fill and cast shadows, leaves unshadowed backdrops alone, and never modifies the stored lighting snapshots. Nonlinear tone mappers are deliberately excluded from this approximation.
3. Weather paint and directional haze use the shared Compatibility transfer helpers. Their existing transparency pass receives an analytic opacity correction against a middle-grey linear receiver of 0.18. This is an inexpensive approximation for other receiver colors. Existing puddle screen samples are decoded before entering the same linear paint calculation. No screen read, texture, pass, light, shadow map or geometry is added.

The two reference values describe shared rendering assumptions, not atmosphere-specific tuning. The diagnostic `compatibility_color_response` shader uniform is not an atmosphere field or saved player preference. The capture profiler uses it to alternate the old/new arithmetic on the same live scene.

## Appearance results

![Forward+ reference, Compatibility before and Compatibility after](backend-comparison.jpg)

The table uses the original pre-edit captures and the final corrected captures. Values are mean displayed court luma with production Retro enabled. The absolute error relative to Forward+ falls by 82–94%, without changing any authored colors.

| Appearance | Forward+ | Compatibility before | Compatibility after |
| --- | ---: | ---: | ---: |
| Casinopolis VIP (`CN1`) | 0.664 | 0.805 | 0.655 |
| Ice Cap | 0.764 | 0.919 | 0.774 |
| Aquarium Park | 0.485 | 0.637 | 0.457 |
| Final Fortress (`EF2`) | 0.267 | 0.145 | 0.253 |

VIP's saturated-channel coverage falls from 80.2% to 34.7% (Forward+ 32.4%). Aquarium falls from 53.5% to 1.0% (Forward+ 0.8%). These counts include deliberately saturated colors and lamps; they are not a claim that every saturated channel is an error. Ice retains white snow, blue ice and reflective highlights. Fortress retains the storm palette while restoring the court, Rings, rails and obstacles.

Two additional default-atmosphere controls also improve: Green Hill changes from 0.775 to 0.543 against a 0.556 reference, and Rooftop Run from 0.951 to 0.739 against 0.748. Neither received individual tuning; the [control sheet](controls-comparison.jpg) and [metrics](control-metrics.json) retain the results. The [scoring-court sheet](scoring-comparison.jpg) checks a second camera position; [native captures](images/) retain both views.

The main sheets use **same-instance response off/on captures** for Compatibility, so the exact models and scene remain fixed. Original pre-edit ablation measurements remain in [image-metrics.json](image-metrics.json). Badnik skins use an independent RNG: separate process launches can choose different cosmetic models even with the same run seed. Original-versus-final Forward+ captures therefore have localized cosmetic differences; the report records them rather than masking them. Same-instance Forward+ response toggles are pixel-identical in both views for all four reported looks, and in the classic view of both control themes. The optional Rooftop scoring control differs in 4,546 pixels confined to the bottom six image rows after camera/Retro cycling; it is not counted as exact-image evidence. Source guards compile the changed shader arithmetic out of Forward+, and the CPU response returns before changing its light.

Restoring Compatibility is exact in three looks. The first Aquarium run varies in 24 of 1,440,000 pixels, by at most 2/255, in a small distant detail; a separate repeat/no-op/restore run is exact. This fluctuation is retained in the receipts and [verification](verification.json). The GL restore check permits at most 3/255 per channel and less than 0.01/255 whole-image mean error; Forward+ checks remain exact. No image region is masked.

## Performance

Measurements use the real, paused Prototype and its production Retro stack on the RTX 4060. The output window is 1440×1000; production Retro renders the 3D world at 692×480 before compositing. Desktop uses 4× MSAA/100% scale; the low-power case uses 0× MSAA/75% scale. FXAA is explicitly disabled in the live view on both backends. `quality.fxaa` in older receipts is the saved default; the process-local pixel override is 0.

Each row contains six alternating off/on/on/off/off/on blocks, 90 warm-up frames and 240 measured frames per block (720 samples per state). Values below are medians of the three block medians. GPU time sums active viewport timings; frame time includes the existing render submission cost. All measured frames remain below 50 ms.

| Compatibility case | GPU off / on (ms) | Frame off / on (ms) | Draw calls off / on |
| --- | ---: | ---: | ---: |
| Fortress, desktop | 4.201 / 4.182 | 10.490 / 10.446 | 2686 / 2686 |
| Ice, desktop | 2.153 / 2.127 | 8.130 / 8.136 | 1658 / 1658 |
| Fortress, low-power | 3.709 / 3.617 | 10.059 / 9.736 | 2261 / 2261 |

There is **no measurable positive overhead in these runs**. Negative differences are run noise, not an asserted optimization. Individual GPU block medians vary by up to 0.232 ms; no extra passes or draw calls are introduced. A separate 50,000-call CPU sample measures the sun normalization at a median **2.65 microseconds per call**, with five block averages spanning 2.56–2.77 microseconds. It runs only when the atmosphere blend changes. [Raw timing blocks and metadata](performance/) preserve the limits of these measurements. This is a desktop-GPU result, not a mobile or integrated-GPU performance guarantee.

## Regression results

- `backend_color_regression.gd`: 13 headless invariants pass; 18 checks pass on Forward+ and 18 on Compatibility, including rendered diffuse lighting, brightness, selective ranges and transparent weather paint.
- Eight final paired Prototype captures: all source/bake authority and lighting transition checks pass. The transition test exercises repeated blend weights, shadowed-to-unshadowed lighting, immutable authoring snapshots and unchanged camera/gameplay state.
- `atmosphere_color_ranges_regression.gd`: 24 checks pass.
- `profile_regression.gd`: zero failures.
- `retro_physics_regression.gd`: eight checks pass, including the subprocess physics replays.
- The broader `pixel_quality_regression.gd` completes 55 checks with **two missing-fixture failures**: this isolated worktree does not contain its full `green_hill:0` / `rooftop_run:4` disk-library bakes. `atmosphere_runtime_regression.gd` likewise cannot start without its `ice_cap:4` bake. Those suites are not reported as passing; the six unchanged review-Act themes used above were freshly baked and loaded through the real Prototype disk path with zero fallbacks.

The headless attempt at the graphical-only defaults capture and a broad import scan were stopped; neither is counted as a completed check. [Check logs](checks/) and [capture receipts](receipts/) preserve the executed results. `git diff --check` passes. Authored Acts and shared atmosphere catalogs have no diff.

## Main integration — 2026-12-01

The approved correction is merged on top of environment integration `188a7d4`. The only merge conflict was the introductory project-brain notes; both histories are preserved. All six production rendering files are identical to the validated `26f617d` implementation. Acts, catalogs, assets, scenes and project settings are unchanged relative to the main parent.

The merged source passes the 13 headless backend invariants, 18 rendered color checks on each backend, 24 color-range checks, 451 atmosphere/catalog checks, 77 Prototype planning checks and the profile regression. The rendered checks again use non-primary screen 0. [Main integration logs](checks/main-merge/) retain the fresh results separately from the original capture evidence.

## Reproduction

Bake the unchanged `res://data/acts/Experiments/atmosphere_review.tres` with `scenes/act_baker.tscn` and `--theme=` for each requested theme. Derived bakes must be rebuilt because the shared shader source participates in the existing pipeline fingerprint.

Run `tools/capture_backend_appearance.ps1` with a fresh `-OutputDirectory`. It defaults to the four reported appearances on both renderers. `-CompareResponse` captures the old arithmetic and restores the correction in the same scene instance. `-Ablation` adds component-isolation frames; use the pre-correction revision for the original diagnosis. `-Profile` alternates response off/on/on/off/off/on after 90 warm-up frames per block and collects 240 frames per block. `-LowPower` uses the isolated 0× MSAA/75% profile. `-Screen` must identify a non-primary display; the GDScript runner verifies it before proceeding.

Run `tests/backend_color_regression.gd` headlessly for response invariants, and graphically on both backends for actual lighting, brightness, selective-range and transparent-overlay pixels. The capture runner also checks the actual production lighting blend, including a shadowed-to-unshadowed transition, repeated weights, immutable source snapshots and unchanged camera/gameplay state.

```powershell
& 'C:/Program Files/Godot/Godot.exe' --headless --path . --script res://tests/backend_color_regression.gd -- --profile
& 'C:/Program Files/Godot/Godot.exe' --path . --screen 0 --resolution 960x480 --windowed --rendering-method gl_compatibility --script res://tests/backend_color_regression.gd
./tools/capture_backend_appearance.ps1 -OutputDirectory test-results/backend/paired -CompareResponse
python tools/analyze_backend_appearance.py test-results/backend/before --after test-results/backend/after --paired test-results/backend/paired --output test-results/backend/verified --verify
```

`tools/analyze_backend_appearance.py` produces the contact sheet and fixed-court statistics from the PNGs. Pillow/NumPy are optional analysis dependencies, not runtime or regression-test dependencies. The analysis region is `(590, 380)`–`(890, 880)` in the 1440×1000 classic view, including floor, Rings and a bumper while excluding the distant scenery. Mean luma is computed from displayed RGB using Rec.709 weights; it is a readability diagnostic, not a physical-light measurement or pixel-parity target.

## Limits

The key normalization approximates a matte horizontal receiver; glossy materials, vertical walls, multiple shadowed local lights and nonlinear tone mapping are not made physically equivalent. The alpha correction approximates different receiver colors without sampling the screen. Contact shadows, native bloom, reflection response and fine antialiasing can still differ. The aim is comparable palette, brightness hierarchy and usable court contrast. Ring tracking, fast character motion and flipper timing still need Alex's play review.
