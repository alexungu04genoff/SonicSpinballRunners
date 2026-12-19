# Repository working agreements

- Use the shared `main` checkout for development, tests, screenshots and game launches. On Alex's Windows machine the project is `E:\Sonic Spinball Runners`. Open its `project.godot` or run `Play Prototype.cmd` there to check the player interface.
- Keep chats on the same checkout. Create a separate worktree only when Alex requests one. For isolated tests, use a separate user data and output directory. Check for concurrent edits and preserve other sessions' files and staging.
- Build with Godot 4 and GDScript. Target Windows first; Android is a possible later platform.
- Read `docs/GAME_DESIGN.md` before major gameplay features or architectural changes. Keep it current with agreed decisions, and distinguish confirmed direction from tentative mechanics and tuning values.
- Gameplay workflow: **Act Geometry Editor → Play Act → Bake Prototype → Play Prototype**. Prototype is the supported roguelite run, with 1–7 Zones, selected Act/theme pools, score targets, finite Balls, SRA Buddy drafts and local telemetry.
- Graphics/performance workflow: **theme/graphics work → Bake Endless → Play Endless**. Endless remains a separate streaming and presentation stress test. Work autonomously within the agreed scope; discuss substantial changes to the gameplay vision first.
- The procedural alpha generator, generated Free Play, Score Attack, old score-gated Green Hill progression and Ice/Spring/Magnet/Practice Chao Lab are retired. Do not reintroduce them. Endless uses three shuffled authored Acts per themed Zone, no score gates and unlimited checkpoint retries. Preserve the Act editor, generic physics modifiers, current SRA Buddies, character/session tuning and ArtBro's presentation work.
- Treat traversable corners, ledges, and tight connections as possible intentional challenges. Keep difficulty estimates separate from collision validity; do not automatically smooth every connection or relax safety checks for harder preferences.
- Keep gameplay physics independent of presentation. An invisible 2D ball owns collisions; collisionless 3D models, scenery, and animations must not control them.
- Create all future atmosphere variants with existing models, textures, and editor controls. Use shared hue ranges, palette, lighting, sky, fog, and weather settings to establish each variant's identity.
- The five base-game themes share one fictional late-Saturn / early-Dreamcast art pipeline, as if each began as an early-classic Sonic 2D stage concept. Prefer a few large, readable motifs, broad patterns and faceted silhouettes over clutter or modern asset realism. Preserve good existing art and modern Hybrid materials. Follow `docs/THEME_IDENTITY.md` and `docs/GEOMETRIC_DENSITY.md`; use canonical Prototype captures for appearance review.
- Resolve physics through shared profiles and centralized modifiers, not scattered character-specific checks. Start with Balanced and Floaty test profiles.
- Prefer clear, maintainable code and existing conventions. Add extensibility only for concrete needs; avoid premature abstractions and unrelated refactors.
- Prioritize fun, playable results. Make sensible implementation decisions, experiment, and include small improvements that support the agreed gameplay vision without overcomplicating the project.
- Use Godot MCP when appropriate to inspect scenes, interact with the editor, run the game, and read output, alongside normal local tools.
- Keep automated testing lightweight: a handful of deterministic regression checks for profile resolution, modifier stacking/reset, scoring, authored loading, and streaming as those systems exist. Use available Godot headless checks for scripts, startup, and scenes. Do not introduce substantial test dependencies or a custom framework for the sandbox.
- Run the game when possible. Report checks actually executed, failures, and what still needs manual playtesting. The user judges feel, flipper timing, camera readability, and polish; maintain only a short useful checklist.
- Keep all visible app, editor, game, and graphical test work on the second (non-primary) monitor. Headless checks may run in the background.
- When opening Godot, select the non-primary monitor at launch, including for the first window before a scene or test can reposition it. Check the display layout again if the monitors change.
- Godot window coordinates start at the virtual desktop's top-left. Query `DisplayServer.screen_get_position()`; do not pass negative primary-relative Windows monitor coordinates directly to `--position`.
- Commit and push completed, meaningful, verified work to GitHub autonomously, including directly to `main`; no repeated permission is needed. Run relevant checks before pushing and use focused, descriptive commits.
- Preserve existing work. Discuss force-pushes, rewriting shared history, or deleting significant existing work before acting. Do not perform public deployments or releases, or download external assets, without the user's approval.
- Check for concurrent changes before editing and again before committing. Stage only your own changes; preserve another conversation's uncommitted work.
- At handoff, give a friendly, concise summary of what was built, useful discoveries, checks actually run, remaining issues, and the commit hash and push status.

## Shared project context

- Read `docs/PROJECT_BRAIN.md` for substantial gameplay, architecture, graphics, performance or design work. It holds history, systems, intent, terminology and collaboration context, not immutable requirements. Current code, current docs and newer agreed decisions take precedence when they conflict.
- Update relevant brain sections when major project facts change; preserve its informal tone and clearly historical sections. Tiny refactors do not need a brain update.
- In project shorthand, **bro means Codex**. Alex, Sol and Codex are equal collaborators with different strengths. Exercise technical/design judgment, suggest improvements, make sensible implementation decisions and challenge ideas when appropriate, within the safety and scope agreements above.
