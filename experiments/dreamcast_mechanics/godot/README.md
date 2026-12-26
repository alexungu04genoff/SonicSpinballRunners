# Gimmick Factory render album

The [roster album](../../dreamcast_surface/review/roster/index.html) supersedes this early capture experiment and the adjacent `album.html`. This folder's `render.ps1` refers to an unfinished `studio.gd`. The current renderer, shaders, pose sampler and verifier live together in [the roster folder](../../dreamcast_surface/review/roster/).

From the repository root, with Node.js 22+, Godot 4.7.2 and a secondary monitor available, run the following command in PowerShell.

```powershell
& .\experiments\dreamcast_surface\review\roster\render.ps1
```

Open the roster folder's `index.html` after verification. The renderer reads the workshop geometry and recreates local images and scratch files, which stay outside Git. It also refreshes the album's existing `machines.js` and `plates.js` snapshots.
