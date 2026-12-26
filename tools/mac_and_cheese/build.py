"""Build independent Mac playtests from the shared checkout, never from a Windows EXE."""

import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import traceback
import zipfile

import templates
from portable_check import NAMES


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUTPUT = templates.CACHE
SPIN = "SpinballRunners"
BUMPER = "BumperShot"
ENGINE = "4.7.2.stable.official.ed1daf0bf"


def run(command, cwd, env, log, expected="", timeout=900):
    print(log.stem, flush=True)
    with log.open("wb") as stream:
        result = subprocess.run(command, cwd=cwd, env=env, stdout=stream, stderr=subprocess.STDOUT,
                                timeout=timeout, creationflags=subprocess.CREATE_NO_WINDOW)
    output = log.read_text(encoding="utf-8", errors="replace")
    errors = [line for line in output.splitlines() if re.search(r"(?:SCRIPT )?ERROR:|^FAIL \|", line)
              and "Failed to read the root certificate store." not in line]
    if result.returncode or expected not in output or errors:
        detail = "\n".join(errors[:8]) or output[-1200:]
        raise RuntimeError(f"{log.stem} failed ({result.returncode}). See {log}\n{detail}")
    for line in output.splitlines():
        if line.startswith("RESULT |") or (expected and expected in line):
            print(line)


def configure(project, game):
    """Apply settings only to the staged project, before any runtime startup."""
    shutil.copyfile(HERE / "playtest_data.gd", project / "playtest_data.gd")
    path = project / "project.godot"
    text = path.read_text(encoding="utf-8-sig")
    if "playtest_data.gd" in text:
        return
    if f'config/name="{NAMES[game]}"' not in text:
        raise ValueError(f"Unexpected game in {project}")
    text = text.replace("[application]", """[application]
config/use_custom_user_dir=true
config/custom_user_dir_name="Playtest"
config/disable_project_settings_override.macos=true""")
    text = text.replace("[display]", """[display]
window/dpi/allow_hidpi=true""")
    if "textures/vram_compression/import_etc2_astc" not in text:
        text = text.replace("[rendering]", """[rendering]
textures/vram_compression/import_s3tc_bptc=true
textures/vram_compression/import_etc2_astc=true""")
    text = text.replace("[rendering]", """[rendering]
rendering_device/driver.macos="metal"
shader_compiler/shader_cache/enabled=false
rendering_device/pipeline_cache/enable=false""")
    if "[playtest]" not in text:
        text += "\n[playtest]\n"
    text = text.replace("[playtest]", f'[playtest]\ndata_id="{game}"')
    text += """
[debug]
file_logging/enable_file_logging=false
file_logging/enable_file_logging.pc=false

[autoload]
PlaytestData="*res://playtest_data.gd"
"""
    path.write_text(text, encoding="utf-8")


def prepare(project, game, godot, env, logs):
    stage = "spin.ps1" if game == SPIN else "bumper.ps1"
    run(["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", HERE / stage,
         "-SourceRoot", ROOT, "-Project", project, "-GodotPath", godot],
        ROOT, env, logs / "stage.log", timeout=2400)
    configure(project, game)
    if game == SPIN:
        main = [godot, "--headless", "--path", project]
        # The imported theme depends on texture caches created by this first pass.
        config = project / "project.godot"
        text = config.read_text(encoding="utf-8")
        try:
            config.write_text(re.sub(r"(?m)^theme/custom=.*$", "", text), encoding="utf-8")
            run(main + ["--import", "--quiet"], logs, env, logs / "import.log")
        finally:
            config.write_text(text, encoding="utf-8")
        cache_log = logs / "cache.log"
        run(main + ["--script", "res://tests/spin_bakes.gd"], logs, env, cache_log, "CACHE_CHECK_COMPLETE")
        for theme in re.findall(r"^BAKE_REQUIRED ([a-z0-9_]+)$", cache_log.read_text(encoding="utf-8"), re.M):
            run(main + ["res://scenes/act_baker.tscn", "--", "--act-rotation", "--theme=" + theme],
                logs, env, logs / f"bake-{theme}.log", "ACT_BAKE_COMPLETE", timeout=2400)
        run(main + ["--import", "--quiet"], logs, env, logs / "import-bakes.log")
        run(main + ["--fixed-fps", "120", "--script", "res://tests/geometry_budget_regression.gd",
                    "--", "--prototype-only"], logs, env, logs / "geometry.log", "0 failures")


def preset(project, game, native):
    if game == SPIN:
        metadata = json.loads(project.with_name(project.name + "-build.json").read_text(encoding="utf-8"))
    else:
        metadata = dict(IncludeFilter="*.json", ExcludeFilter="addons/*", Tests=[])
    plugin, = (project / "addons").glob("*/plugin.gd")
    source = plugin.read_text(encoding="utf-8")
    hook = re.search(r"(?m)^([ \t]+)func _export_begin\(.*\) -> void:\n", source)
    if not hook:
        raise RuntimeError("Export plugin entry point changed")
    # Godot signs the stock runtime as nested code before sealing the bundle.
    if "add_shared_object(" not in source:
        source = (source[:hook.end()] + hook[1] * 2 +
                  'add_shared_object(OS.get_environment("MAC_PLAYER"), PackedStringArray(), "Contents/MacOS")\n'
                  + source[hook.end():])
        plugin.write_text(source, encoding="utf-8")
    # Godot resolves PNG icons through the staged project's texture importer.
    path = "res://assets/ui/runners/ring.png"
    if game == BUMPER:
        shutil.copyfile(ROOT / "assets/ui/runners/guests/emerl.png", plugin.parent / "emerl.png")
        path = "res://addons/playtest_export/emerl.png"
    (project / "export_presets.cfg").write_text(f"""[preset.0]
name="Felix"
platform="macOS"
runnable=true
export_filter="all_resources"
include_filter="{metadata['IncludeFilter']}"
exclude_filter="{metadata['ExcludeFilter']}"
script_export_mode=0

[preset.0.options]
export/distribution_type=0
custom_template/release="{native.as_posix()}/portable.zip"
binary_format/architecture="universal"
debug/export_console_wrapper=0
application/bundle_identifier="local.macandcheese.{game.lower()}"
application/short_version="1.0"
application/version="1.0"
application/icon="{path}"
application/export_angle=2
display/high_res=true
codesign/codesign=1
codesign/entitlements/custom_file="{native.as_posix()}/empty.plist"
notarization/notarization=0
ssh_remote_deploy/enabled=false
""", encoding="utf-8")
    return [project / test.removeprefix("res://") for test in metadata["Tests"]]


def check_pack(pack, tests, game, godot, env, logs):
    # Use a clean working directory so the checkout cannot satisfy missing resources.
    def check(label, engine, args, expected=""):
        profile = logs / label
        profile.mkdir()
        isolated = dict(env, APPDATA=str(profile), LOCALAPPDATA=str(profile), POCKET_REVIEW=str(profile))
        if label == "startup":
            # Official release templates only support automatic PCK discovery.
            # Windows expects the matching PCK next to the executable. macOS
            # looks in Contents/Resources, which verify_bundle checks separately.
            target = profile / (NAMES[game] + ".exe")
            shutil.copyfile(engine, target)
            shutil.copyfile(pack, profile / (NAMES[game] + ".pck"))
            command = [target, "--headless", *args]
        else:
            command = [engine, "--headless", "--main-pack", pack, *args]
        run(command, profile, isolated,
            logs / f"{label}.log", expected)

    check("startup", OUTPUT / "templates/windows_release_x86_64.exe", ["--quit-after", "100"],
          "Bumper Shot / Felix Debug Edition ready" if game == BUMPER else "Godot Engine")
    check("data", godot, ["--script", HERE / "data_check.gd", "--quit-after", "600"],
          "Playtest data verification passed")
    if game == BUMPER:
        check("sandbox", godot, ["--script", HERE / "bumper_check.gd"], "Felix Bumper verification passed")
        check("workshop", godot, ["--script", ROOT / "experiments/pocket_arcade/godot/arcade_check.gd",
                                  "--", "--guest"], "verification passed")
    for test in tests:
        check(test.stem, godot, ["--script", test], "0 failures")
    if game == SPIN:
        # Run the existing six-Act integration test unchanged apart from its
        # writable fixture directory. The exported res:// pack is read-only.
        gameplay = logs / "prototype_run_regression.gd"
        script = (ROOT / "tests" / gameplay.name).read_text(encoding="utf-8")
        gameplay.write_text(script.replace("res://test-results", "user://test-results"), encoding="utf-8")
        check("gameplay", godot, ["--script", gameplay], "0 failures")


def package(project, game, godot, env, logs):
    import verify
    native = logs / "native"
    run([sys.executable, "-B", HERE / "portable.py", "--template", OUTPUT / "templates/macos.zip",
         "--out", native, "--game", game], logs, env, logs / "launcher.log")
    configure(project, game)
    tests = preset(project, game, native)
    player = native / NAMES[game]
    (native / "Game").rename(player)
    env["MAC_PLAYER"] = player.as_posix()
    main = [godot, "--headless", "--path", project]
    run(main + ["--import", "--quiet"], logs, env, logs / "import-final.log")
    zip_path = logs / (NAMES[game] + " - macOS.zip")
    run(main + ["--export-release", "Felix", zip_path, "--quiet"], logs, env, logs / "export.log",
        timeout=1800)
    # Append only a sibling README. Keep Godot's ZIP modes and signed contents intact.
    with zipfile.ZipFile(zip_path, "a") as archive:
        archive.writestr("README.txt", (HERE / "README_RO.txt").read_bytes())
    pack = verify.inspect(zip_path, game, NAMES[game])
    check_pack(pack, tests, game, godot, env, logs)
    destination = OUTPUT / zip_path.name
    if zip_path.drive != destination.drive:
        # Keep a previous successful build intact even on a failed cross-volume copy.
        with tempfile.NamedTemporaryFile(dir=OUTPUT, delete=False, suffix=".tmp") as pending:
            with zip_path.open("rb") as source:
                shutil.copyfileobj(source, pending, 1024 * 1024)
        zip_path = Path(pending.name)
    zip_path.replace(destination)
    print(f"Verified {destination} ({destination.stat().st_size:,} bytes)")


def build(game, work, godot):
    print(f"\n{NAMES[game]}\nWorkspace: {work}")
    logs = Path(tempfile.mkdtemp(prefix=game + "-", dir=work))
    profile = logs / "profile"
    profile.mkdir()
    env = dict(os.environ, APPDATA=str(profile), LOCALAPPDATA=str(profile),
               TEMP=str(profile), TMP=str(profile), POCKET_SOURCE=str(ROOT))
    env.pop("SSR_BUDDY_PILOT", None)
    run([godot, "--headless", "--version"], logs, env, logs / "editor.log", ENGINE)
    # Spinball imports thousands of small assets. Prefer local temporary storage
    # for its throwaway project. Skyline exports res:// paths under test-results.
    if game == SPIN and shutil.disk_usage(tempfile.gettempdir()).free > 5 * 1024 ** 3:
        with tempfile.TemporaryDirectory(prefix="MacAndCheese-") as directory:
            project = Path(directory) / game
            prepare(project, game, godot, env, logs)
            package(project, game, godot, env, logs)
    else:
        project = work / game
        prepare(project, game, godot, env, logs)
        package(project, game, godot, env, logs)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, default=Path(r"C:\Program Files\Godot\Godot.exe"))
    parser.add_argument("--game", choices=NAMES, help="Rebuild just one application")
    args = parser.parse_args()
    templates.prepare()
    work = Path(tempfile.mkdtemp(prefix="build-", dir=OUTPUT))
    failed = []
    for game in [args.game] if args.game else NAMES:
        try:
            build(game, work, args.godot.resolve())
        except Exception:
            traceback.print_exc()
            failed.append(game)
    if failed:
        sys.exit("Failed: " + ", ".join(failed))


if __name__ == "__main__":
    main()
