"""Run from the checkout. The capture folder and isolated Godot profile live outside it."""
import argparse
import json
import os
from pathlib import Path
import subprocess

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]


def record(folder, jobs, scout=False, screen=0, sparse=False):
    root = Path(folder).resolve()
    if root.is_relative_to(PROJECT):
        raise ValueError("Choose a capture folder outside the game repository.")
    root.mkdir(exist_ok=True, parents=True)
    job = root / (jobs[0]["name"] + ".jobs.json")
    job.write_text(json.dumps(jobs), encoding="utf-8")
    log = job.with_suffix(".log")
    profile = root / "profile"
    profile.mkdir(exist_ok=True)
    env = dict(os.environ, APPDATA=str(profile), LOCALAPPDATA=str(profile))
    env.pop("SSR_BUDDY_PILOT", None)
    display = ["--headless", "--disable-render-loop"] if scout else [
        "--screen", str(screen), "--position", "16,45", "--resolution", "1600x900",
        "--rendering-method", "forward_plus", "--rendering-driver", "vulkan", "--disable-vsync"]
    if sparse:
        if any(set(spec) & {"tour", "portraits", "reveal"} for spec in jobs):
            raise ValueError("Sparse recording only supports playfield shots.")
        display.extend(["--disable-render-loop", "--minimized"])
    cmd = [env.get("GODOT", r"C:\Program Files\Godot\Godot.exe"), "--path", str(PROJECT),
           *display, "--fixed-fps", "30", "--audio-driver", "Dummy", "--log-file", str(log),
           "--script", "res://experiments/trailer/record.gd", "--", root.as_posix(), job.as_posix()]
    if sparse:
        cmd.append("--sparse")
    for spec in jobs:
        if "tour" in spec:
            cmd.append("--seed=" + str(spec["tour"]))
    with job.with_suffix(".txt").open("w") as log_out:
        result = subprocess.run(cmd, cwd=PROJECT, env=env, stdout=log_out, stderr=subprocess.STDOUT,
                                timeout=max(420, 180 * len(jobs)), creationflags=(
                                    getattr(subprocess, "CREATE_NO_WINDOW", 0) | getattr(subprocess, "IDLE_PRIORITY_CLASS", 0)))
    text = job.with_suffix(".txt").read_text(encoding="utf-8", errors="replace")
    print(text[-1800:])
    if result.returncode or "SCRIPT ERROR:" in text or "TAKE " not in text:
        raise SystemExit(1)


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("folder")
    cli.add_argument("jobs", help="JSON array of shot specifications")
    cli.add_argument("--scout", action="store_true", help="Log events without rendering")
    cli.add_argument("--screen", type=int, default=0)
    cli.add_argument("--sparse", action="store_true", help="Render selected playfield frames offscreen")
    args = cli.parse_args()
    record(args.folder, json.loads(Path(args.jobs).read_text(encoding="utf-8")), args.scout, args.screen, args.sparse)
