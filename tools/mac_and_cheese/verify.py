"""Verify an exported Mac ZIP before running Godot tests on its own PCK."""

import re
import shutil
import struct
import zipfile
from pathlib import Path, PurePosixPath


def directory(pack):
    with pack.open("rb") as stream:
        magic, version, major, minor, patch, flags, base, index = struct.unpack("<4s5I2Q", stream.read(40))
        if (magic, version, major, minor, patch, flags) != (b"GDPC", 4, 4, 7, 2, 2):
            raise ValueError("Expected standard unencrypted Godot 4.7.2 pack")
        stream.seek(index)
        count, = struct.unpack("<I", stream.read(4))
        paths = set()
        for _ in range(count):
            length, = struct.unpack("<I", stream.read(4))
            name = stream.read(length).rstrip(b"\0").decode("utf-8")
            offset, size, _, flags = struct.unpack("<QQ16sI", stream.read(36))
            if flags or base + offset + size > index or name in paths or ".." in PurePosixPath(name).parts:
                raise ValueError(f"Bad pack entry {name}")
            paths.add(name)
    return paths


def check_resources(pack, game):
    paths = directory(pack)
    pack.with_suffix(".inventory").write_text("\n".join(sorted(paths)), encoding="utf-8")
    forbidden = re.compile(r"(^|/)(screenshots?|captures?|review|tests?|addons|test-results|"
                           r"backgrounds|local|\.git)(/|$)|\.(zip|exe|dll|ps1|py|log|html|js)$|"
                           r"(_check|_regression|act_baker)\.gd$", re.I)
    reference_only = {"experiments/visual_lab/asset_manifest.json", "assets/audio/runners/sources.json",
                      "assets/ui/hud/sources.json"}
    extras = sorted(path for path in paths if forbidden.search(path) or path in reference_only)
    if extras:
        raise ValueError(f"Unexpected development files: {extras[:15]}")
    required = {"project.binary", "playtest_data.gd"}
    if game == "SpinballRunners":
        required.update({"scenes/prototype_run.tscn", "docs/buddy_100_candidates.json",
                         "assets/ui/buddies/pilot/sources.json", "data/prototype_export_defaults.cfg"})
        boards = {f"data/acts/Authored/Board {n}.tres" for n in range(1, 31)}
        actual = {p for p in paths if p.startswith("data/acts/") and p.endswith(".tres")}
        if actual != boards:
            raise ValueError(f"Incorrect Board set: {actual ^ boards}")
        themes = {Path(p).stem for p in paths if re.fullmatch("data/atmospheres/[^/]+[.]cfg", p)}
        if len(themes) != 16:
            raise ValueError(f"Expected 16 Zone atmospheres, found {themes}")
        for board in boards:
            required.update(board[:-5] + ".bake/" + zone + ".res" for zone in themes)
        if any(p.startswith(("art/", "skyline/", "experiments/pocket_arcade/")) for p in paths):
            raise ValueError("Unexpected card workshop content in Spinball")
    else:
        required.update({"main.tscn", "bumper.gd", "catalog.json", "art/emerl.png"})
        if sum(p.startswith("art/") and p.endswith(".png") for p in paths) != 101:
            raise ValueError("Expected 100 Buddy portraits and Emerl")
        if sum(p.startswith("skyline/") and p.endswith(".scn") for p in paths) != 16:
            raise ValueError("Expected 16 Skyline environments")
        if any(p.startswith(("scripts/prototype/", "data/acts/")) for p in paths):
            raise ValueError("Unexpected pinball content in workshop")
    if required - paths:
        raise ValueError(f"Missing game data: {sorted(required - paths)[:15]}")
    print(f"Checked {len(paths)} packaged paths")


def inspect(zip_path, game, title):
    from portable_check import verify_bundle
    with zipfile.ZipFile(zip_path) as archive:
        names = archive.namelist()
        if len(names) != len(set(names)) or "README.txt" not in names:
            raise ValueError("Duplicate members or missing instructions")
        for name in names:
            if name != "README.txt" and not name.startswith(title + ".app/"):
                raise ValueError(f"Extra file in ZIP: {name}")
            if ".." in PurePosixPath(name).parts:
                raise ValueError("Invalid archive path")
        archive.read("README.txt").decode("ascii")
        verify_bundle(archive, game)
        item, = [name for name in names if name.endswith(".pck")]
        pack = zip_path.with_suffix(".pck")
        with archive.open(item) as source, pack.open("wb") as target:
            shutil.copyfileobj(source, target, 1024 * 1024)
    check_resources(pack, game)
    return pack
