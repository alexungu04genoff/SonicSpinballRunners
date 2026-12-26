"""One uninterrupted tape, seven independent input replays. Only the pulse moves."""
import argparse
from copy import deepcopy
import json
from pathlib import Path
import shutil
import sys

import lab

OFFSETS = (-100, -50, -25, 0, 25, 50, 100)


def shifted(base, side, pulse, ms):
    pulse, ms = int(pulse), int(ms)
    channel = ["left", "right"].index(side)
    tape = base["tape"]
    starts = [i for i, frame in enumerate(tape) if frame[channel] and (not i or not tape[i-1][channel])]
    if not 1 <= pulse <= len(starts):
        raise ValueError(f"Choose a {side} pulse from 1 to {len(starts)}")
    at = starts[pulse-1]
    end = next((i for i in range(at, len(tape)) if not tape[i][channel]), len(tape))
    delta = ms * 120 // 1000
    if (at + delta <= 0 or end + delta >= len(tape) or end >= len(base["states"])
            or any(tape[i][1-channel] for i in range(min(at,at+delta),max(end,end+delta)))):
        raise ValueError("Pulse outside recorded Act or overlapping another button")
    shifted = deepcopy(tape)
    for i in range(at, end):
        shifted[i][channel] = False
    if any(shifted[i][channel] for i in range(at+delta-1,end+delta+1)):
        raise ValueError("Shift merges neighboring presses")
    for i in range(at+delta, end+delta):
        shifted[i][channel] = True
    return at, shifted


def check(base, branch):
    ms = int(branch["ms"])
    at, tape = shifted(base, branch["side"], branch["pulse"], ms)
    first = next((i for i,(l,r) in enumerate(zip(tape,base["tape"])) if l != r), len(base["states"]))
    if ms and first != min(at,at+ms*120//1000):
        raise ValueError("Unexpected first input difference")
    if branch["tape"] != tape[:len(branch["tape"])] or len(branch["tape"]) <= first and ms:
        raise ValueError("Observed controls differ from scheduled replay")
    size = first+1 if ms else len(base["states"])
    if size > len(branch["states"]) or branch["states"][:size] != base["states"][:size]:
        raise ValueError(f"State diverged before offset {ms} ms")
    a = branch["acts"][0]
    trace = a["recording"]
    if len(trace["frames"]) != len(branch["states"])+1 or any(f[0] != i for i,f in enumerate(trace["frames"])):
        raise ValueError("Missing full-rate frames")
    if not ms and (a != base["acts"][0] or branch["tape"] != tape or branch["states"] != base["states"]):
        raise ValueError("Unchanged-input replay diverged")
    return dict(ms=ms, tick=at+ms*120//1000, verified=True, prefix=first, trace=trace, drains=a["drains"],
                retries=a["retries"], cleared=a["cleared"], target=a["target"],
                outcome="clear" if a["cleared"] else branch["outcome"])


def load(folder):
    rows = list(lab.felix.read_runs(folder / "runs.jsonl"))
    base, = [r for r in rows if not r["replay"]]
    result = []
    for side, pulse in sorted({(r["side"], r["pulse"]) for r in rows if r["replay"]}):
        matched = sorted([r for r in rows if r["replay"] and r["side"] == side and r["pulse"] == pulse],
                         key=lambda r: r["ms"])
        if [r["ms"] for r in matched] != list(OFFSETS):
            print(f"Incomplete offsets for {side} {pulse}. Retain raw rows, omit from synchronized view.")
            continue
        branches = [check(base,r) for r in matched]
        result.append(dict(title=f"{side.title()} flipper · press {int(pulse)}", side=side, board=base["order"][0],
                           tick=branches[3]["tick"], end=max(x["trace"]["frames"][-1][0] for x in branches),
                           character=base["character"], profile=base["profile"], config=base["config"],
                           seed=base["seed"], slot=1, branches=branches))
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--side", choices=["left","right"], default="left")
    parser.add_argument("--pulse", type=int, default=1)
    parser.add_argument("--seconds", type=lab.felix.bounded(5,45), default=22)
    parser.add_argument("--config", choices=lab.CONFIGS, default="D")
    parser.add_argument("--profile", choices=lab.PROFILES, default="regular")
    parser.add_argument("--seed", type=lab.felix.bounded(1,2**31-1), default=18)
    parser.add_argument("--workers", type=lab.felix.bounded(1,3), default=1)
    parser.add_argument("--minutes", type=lab.felix.bounded(1,30), default=5)
    parser.add_argument("--godot", type=Path, default=shutil.which("godot4") or shutil.which("godot")
                        or r"C:\Program Files\Godot\Godot.exe")
    a = parser.parse_args()
    a.out = a.out.resolve()
    if not a.out.is_relative_to(lab.OUTPUT.resolve()) or a.out == lab.OUTPUT.resolve():
        parser.error("Use a folder under test-results/human.")
    a.worker = "res://experiments/pinball_gauntlet/human/branch/tape.gd"
    a.extension = dict(worker="butterfly", human_sha256=lab.sources(),
                       branch_sha256=lab.digest({p.name:p.read_text(encoding="utf-8")
                                                 for p in (lab.HERE/'branch').glob("*.gd")}))
    a.check_parity = a.full = a.audit = False
    a.limit, a.reserve_mib, a.worker_mib = 8, 1536, 1800
    curve, mode = lab.CONFIGS[a.config]
    job = dict(profile=a.profile, config=a.config, style="bro", character="sonic", personality="felix",
               variant="normal", params=lab.parameters(a.profile,"normal",[],0), curve=curve, mode=mode,
               pilot=False, seed=a.seed, phase="tape", course="demo", full=False, seconds=a.seconds,
               act_seconds=240, trace=True, replay=False)
    job["experiment"] = lab.digest(job)[:16]
    a.jobs = [job]
    def verify(r, manifest):
        if any(r[k] != v for k,v in manifest.items() if k != "commands"):
            raise ValueError("Replay configuration mismatch")
        if len(r["tape"]) != r["ticks"] or len(r["states"]) != r["acts"][0]["ticks"]:
            raise ValueError("Missing ticks from tape")
        if r["replay"]:
            check(base,r)
    a.verify = verify
    if lab.felix.run(a):
        return 3
    base, = [r for r in lab.felix.read_runs(a.out/"runs.jsonl") if not r["replay"]]
    a.jobs = []
    for ms in OFFSETS:
        tick, tape = shifted(base, a.side, a.pulse, ms)
        request = dict(job, replay=True, side=a.side, pulse=a.pulse, ms=ms, commands=tape)
        request["experiment"] = lab.digest(request)[:16]
        a.jobs.append(request)
    result = lab.felix.run(a)
    for study in load(a.out):
        print(study["title"], [(b["ms"],b["outcome"],b["drains"],b["trace"]["frames"][-1][3])
                               for b in study["branches"]])
    return result


if __name__ == "__main__":
    sys.exit(main())
