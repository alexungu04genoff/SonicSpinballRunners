# Playtest Bro

Open a saved Act in the Act Geometry Editor and click **Watch Bro**. Bro plays it in a separate Prototype window. The editor’s selected theme carries over. To choose one or more files directly, open **Playtest Bro.cmd**.

Bro plays single-Act Practice with the regular character physics and controls. It charges and releases Launch Tubes, serves ordinary spawns, steers, times flipper strokes, uses a charged Special and can request a normal retry when the ball gets stuck. It reads the live table on each run, so an Act can be new, edited or stored outside the project.

During free play, the overlay shows the live steering direction and stick strength, or **Coasting**. The JSON field `steering_seconds` records left, right and neutral input while the Ball is free. Its `applied` and `counter` values measure time with a physical steering impulse and the part spent countersteering.

In Prototype, a striped rail across the exit returns early shots. Earning the target lights the Goal. Touching the lit Goal opens the rail when another Act is ready and starts the usual handoff. A solo Act and the final Act keep their rail in place as the run finishes.

## Batch play

From the project directory in PowerShell:

```powershell
& '.\Playtest Bro.cmd' -ActPath 'data\acts\Authored\Sunbell Cove.tres' -Attempts 3
& '.\Playtest Bro.cmd' -Headless -Folder 'data\acts\Authored' -Attempts 3 -Seconds 120 -ReportPath 'test-results\bro-pool.json'
```

The headless launcher defaults to the production pool when no file or folder is supplied. A folder includes its immediate `.tres` files. Use `-Character`, `-Theme` or `-Seed` to change the defaults of Sonic, Green Hill and seed 18. Each attempt starts a fresh run on the same seed and varies Bro’s shot choices. `-Seconds` limits simulated play time per attempt.

A **clear** records Prototype accepting a Goal Ring touch after the score target lights. Each trial records the source path, Act fingerprint, score, target and Goal times, rings, drains, plunger releases, flipper hits and retries. The trial duration includes the serve and checkpoint transfers. The score and Goal timestamps use Prototype’s gameplay clock. A time limit means that attempt ended without a witnessed clear.

The results window shows a summary and the JSON file location. The default folder is `user://playtest_bro`. Headless exit code 0 means every selected Act had a clear, 1 means at least one Act had no clear, and 2 indicates an input, load or report error.
