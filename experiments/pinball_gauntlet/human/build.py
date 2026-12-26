"""Build the standalone Human Element workshop from verified local evidence."""
import argparse
import hashlib
import json
from pathlib import Path

import butterfly
import lab
from effects import effects

FELIX = lab.felix
ARCHIVE = lab.archive


def check_folder(path):
    if not path.resolve().is_relative_to(lab.OUTPUT.resolve()):
        raise ValueError(f"Expected a local Human Element data directory, got {path}")
    return ARCHIVE.read(path/"metadata.json")


def signatures(meta):
    return tuple(meta[k] for k in ("source_sha256", "godot_sha256", "human_sha256", "hz"))


def audit_rows(path):
    rows = FELIX.read_runs(path / "runs.jsonl")
    for r in rows:
        if r["full"] or not r["instrumented"] or r["phase"] not in ("opening","diagnostic","challenge","pilot"):
            raise ValueError("Keep controls, assembly checks and pilot calibration jobs separate.")
        if r["pilot"] != (r["phase"] == "pilot") or (r["curve"],r["mode"]) != lab.CONFIGS[r["config"]]:
            raise ValueError("Study labels disagree with game settings")
        if r["physics"]["scale_with_combo"] != (r["mode"] != "stock") or (
                r["mode"] != "stock" and r["physics"]["combo_boost"] != int(r["mode"][1:])):
            raise ValueError("Combo speed mismatch")
        if r["variant"] not in ("normal","delay","timing","fixed","no_steer") or r["profile"] not in lab.PROFILES:
            raise ValueError("Unknown control")
        lab.verify(r,{})
        yield r


def render(args):
    meta = check_folder(args.directory)
    runs, wings, names, catalog, revisions = [], [], set(), {}, {}
    digest = hashlib.sha256()
    for path in [args.directory,*args.include]:
        info = check_folder(path)
        if (signatures(info) != signatures(meta) or info["worker"] != "worker" or
                info["audit_sha256"] != meta["audit_sha256"]):
            raise ValueError("Incompatible engines, sources or observer scripts")
        revisions[path.name] = info["revision"]
        for r in audit_rows(path):
            if r["experiment"] in names:
                raise ValueError("Duplicate job")
            names.add(r["experiment"])
            if r["roster"] not in catalog:
                catalog[r["roster"]] = ARCHIVE.roster(path, r["roster"])
            runs.append(r)
    if not runs or 52 not in catalog:
        raise ValueError("Provide at least one production job")
    runs.sort(key=lambda r: (("opening","diagnostic","challenge","pilot").index(r["phase"]),
                              r["seed"],list(lab.PROFILES).index(r["profile"]),r["config"],
                              r["character"],r["personality"],r["variant"],r["params"]["low"],r["experiment"]))
    for r in runs:
        digest.update(ARCHIVE.compact(r).encode())
        audit = r.pop("audit")
        r["motion"] = dict(launches=len(audit["launches"]), shots=len(audit["shots"]),
                           rollbacks=sum(x["rollback"] for x in audit["launches"]),
                           launch=next(iter(audit["launches"]), None), shot=next(iter(audit["shots"]), None))
        for a in r["acts"]:
            a.pop("recording",None)
            a["effects"] = effects(a)
    for folder in args.wings:
        info = check_folder(folder)
        if signatures(info) != signatures(meta) or info["worker"] != "butterfly":
            raise ValueError("Branch provenance differs")
        revisions[folder.name] = info["revision"]
        for study in butterfly.load(folder):
            digest.update(ARCHIVE.compact(study).encode())
            wings.append(study)
    production = {x["id"] for x in catalog[52]}
    cards = [dict(x,pilot=x["id"] not in production) for x in catalog.get(100,catalog[52])]
    if not production <= {x["id"] for x in cards}:
        raise ValueError("Expanded catalogue omits production cards")
    verdict = []
    sha = digest.hexdigest()
    if args.study:
        article = ARCHIVE.read(lab.HERE/"study.json")
        if article["evidence"] != sha:
            raise ValueError("Findings require the exact measured sample")
        verdict = article["verdict"]
    data = dict(metadata=dict(meta,evidence=sha,revisions=revisions),runs=runs,catalog=cards,
                verdict=verdict,wings=wings)
    page = (lab.HERE/"dashboard.html").read_text(encoding="utf-8")
    page = page.replace("<!--WINGS-->", "<script>"+(lab.HERE/"wings.js").read_text(encoding="utf-8")+"</script>")
    page = page.replace("/* evidence */",ARCHIVE.compact(data).replace("<","\\u003c"))
    html = args.directory/"index.html"
    temp = html.with_suffix(".tmp")
    temp.write_text(page, encoding="utf-8")
    temp.replace(html)
    print(f"{len(runs)} starts, {len(cards)} cards, {len(wings)} seven-way comparisons. SHA-256 {sha}\n{html.resolve()}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory",type=Path)
    parser.add_argument("--include",nargs="+",type=Path,default=[])
    parser.add_argument("--wings",nargs="+",type=Path,default=[])
    parser.add_argument("--study",action="store_true")
    render(parser.parse_args())
