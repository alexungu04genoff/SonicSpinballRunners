"""Cache and authenticate standard Godot 4.7.2 templates without changing the editor."""

import concurrent.futures
import hashlib
import subprocess
import zipfile
from pathlib import Path


CACHE = Path(__file__).resolve().parents[2] / "test-results/mac-and-cheese"
URL = ("https://github.com/godotengine/godot-builds/releases/download/"
       "4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz")
SIZE = 1281349702
SHA256 = "f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011"


def fetch_part(span):
    start, stop = span
    part = CACHE / f"part-{start}"
    if not part.exists() or part.stat().st_size != stop - start:
        subprocess.run(["curl.exe", "--fail", "--silent", "--show-error", "--location",
                        "--retry", "4", "--retry-all-errors", "--max-time", "180",
                        "--range", f"{start}-{stop - 1}", "--output", part, URL], check=True)
    if part.stat().st_size != stop - start:
        raise RuntimeError(f"Unexpected template download size for {part}")
    return part


def prepare():
    CACHE.mkdir(parents=True, exist_ok=True)
    archive = CACHE / "templates.tpz"
    if not archive.exists() or archive.stat().st_size < SIZE:
        print("Downloading official Godot 4.7.2 templates...", flush=True)
        # A dropped connection on the 1.28 GB archive should not restart the download.
        with archive.open("ab") as target, concurrent.futures.ThreadPoolExecutor(5) as pool:
            chunk = 16 * 1024 * 1024
            spans = [(i, min(i + chunk, SIZE)) for i in range(target.tell(), SIZE, chunk)]
            for path in pool.map(fetch_part, spans):
                target.write(path.read_bytes())
                path.unlink()
    digest = hashlib.sha256()
    with archive.open("rb") as source:
        while block := source.read(1024 * 1024):
            digest.update(block)
    if digest.hexdigest() != SHA256:
        raise RuntimeError(f"Template SHA-256 mismatch. Remove {archive} and retry.")
    with zipfile.ZipFile(archive) as source:
        for item in ("templates/macos.zip", "templates/windows_release_x86_64.exe"):
            source.extract(item, CACHE)
    print("Verified official templates.", flush=True)


if __name__ == "__main__":
    prepare()
