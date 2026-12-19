"""Refresh the game's tracked models from the local extraction and pose-bake outputs."""

import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LOCAL = ROOT / "experiments/visual_lab/local"
MODELS = ROOT / "assets/models"
BADNIKS = ("beeton", "ganigani", "eggpawn")
WILDLIFE = ("flicky", "picky", "pecky", "pocky", "ricky", "rocky", "cookie")


def current_mesh(source):
    reduced = source.with_suffix(".low.glb")
    if reduced.is_file() and (not source.exists() or reduced.stat().st_mtime_ns >= source.stat().st_mtime_ns):
        return reduced
    return source


def runtime_files():
    rigs = LOCAL / "runners-decomp"
    for roster_entry in sorted((ROOT / "data/characters").glob("*.tres")):
        actor = roster_entry.stem
        # Lab bakes write directly to assets/models. Procedural Chaos has no
        # file, and the two Team Eggman guest rigs are handled by guest_files.
        if actor in {"emerl", "marine", "chaos", "metal_sonic", "eggman"}:
            continue
        directory = MODELS / actor
        if actor == "sage":
            yield LOCAL / "sage-flight-study/game/sage.glb", directory / "motion.glb"
            continue
        motion = rigs / actor / f"{actor.capitalize()} Runners - original animations.glb"
        poses = LOCAL / "runtime" / f"{actor}_runners_poses.glb"
        yield current_mesh(motion), directory / "motion.glb"
        yield current_mesh(poses), directory / "poses.glb"
        yield poses.with_suffix(".png"), directory / "poses.png"
    for actor in BADNIKS:
        # The full field models preserve their eyes and appendages.
        yield rigs / actor / f"{actor.capitalize()} Runners - original animations.glb", MODELS / actor / "motion.glb"
    for actor in WILDLIFE:
        yield rigs / actor / "Runners animal.glb", MODELS / actor / "idle.glb"


def guest_files():
    # Metal Sonic and the Eggmobile use their original shared guest paths.
    guest = ROOT / "test-results/team-eggman-source-review"
    if guest.is_dir():
        for name in ("eggmobile", "bomb", "metal", "metal_runners_poses"):
            yield current_mesh(guest / (name + ".glb")), MODELS / "guests" / (name + ".glb")
        yield guest / "metal_runners_poses.png", MODELS / "guests/metal_runners_poses.png"


if __name__ == "__main__":
    files = [*runtime_files(), *guest_files()]
    missing = [source for source, _ in files if not source.is_file()]
    if missing:
        raise SystemExit("Missing model inputs:\n" + "\n".join(map(str, missing)))
    for source, target in files:
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, target)
    print(f"Copied {len(files)} runtime files to {MODELS}")
