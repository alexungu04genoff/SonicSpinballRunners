"""Prepare a Universal 2 launcher and the stock Godot player for signed ZIP export."""

import argparse
import os
from pathlib import Path
import plistlib
import struct
import subprocess
import sys
import zipfile

from portable_check import NAMES


ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / "test-results/mac-and-cheese/zig-0.14.1"
ZIG_WHEEL = (
    "https://files.pythonhosted.org/packages/9d/53/"
    "b15661c6f4442c0e1ec1223c17f7a47e5cc108cb171bbdadbc675479582d/"
    "ziglang-0.14.1-py3-none-win_amd64.whl"
    "#sha256=e4f7e089a44d5ce34181853a90cdb8456e63c6640f5d44b844a117055326c375"
)
PLAYER = "macos_template.app/Contents/MacOS/godot_macos_release.universal"


def compiler():
    """Keep the Windows cross-compiler and its caches out of the system install."""
    zig = CACHE / "ziglang/zig.exe"
    CACHE.mkdir(parents=True, exist_ok=True)
    if not zig.is_file():
        subprocess.run(
            [sys.executable, "-m", "pip", "--disable-pip-version-check", "install",
             "--target", CACHE, "--no-cache-dir", "--no-compile", "--no-deps", ZIG_WHEEL],
            check=True, env=dict(os.environ, TMP=str(CACHE), TEMP=str(CACHE)),
        )
    return zig


def launcher(out, game):
    # FAT_MAGIC plus two fat_arch records. Copy the CPU subtype from each
    # compiler output and align the slices to the larger arm64 page size.
    zig = compiler()
    data = bytearray(struct.pack(">II", 0xCAFEBABE, 2) + bytes(40))
    for index, (arch, expected) in enumerate((("x86_64", 0x01000007), ("aarch64", 0x0100000C))):
        executable = out / arch
        # Leave room for Godot's built-in signer to add LC_CODE_SIGNATURE on Intel.
        subprocess.run(
            [zig, "cc", "-target", f"{arch}-macos.11.0", "-Wl,-headerpad,0x100", "-Os", "-Wall", "-Wextra",
             "-Werror", f'-DGAME_DIR="{game}"', f'-DGAME_NAME="{NAMES[game]}"',
             Path(__file__).with_suffix(".c"), "-o", executable],
            check=True, cwd=out, env=dict(os.environ, ZIG_GLOBAL_CACHE_DIR=str(CACHE / "cache")),
        )
        binary = executable.read_bytes()
        magic, cpu, subtype, kind = struct.unpack_from("<IIII", binary)
        if (magic, cpu, kind) != (0xFEEDFACF, expected, 2):
            raise RuntimeError(f"Invalid Mach-O executable for {arch}")
        data.extend(bytes(-len(data) % (1 << 14)))
        struct.pack_into(">IIIII", data, 8 + 20 * index, cpu, subtype, len(data), len(binary), 14)
        data.extend(binary)
    return data


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--template", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--game", choices=["SpinballRunners", "BumperShot"], required=True)
    args = parser.parse_args()
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(args.template) as source:
        # Keep the stock player under its normal name in Contents/MacOS.
        # Godot signs it through add_shared_object before sealing the launcher.
        (out / "Game").write_bytes(source.read(PLAYER))
        # The launcher uses only libSystem. An explicit empty plist avoids
        # library-validation exceptions. Godot removes this file after export.
        # Godot 4.7.2's plist parser requires separate <dict> tags.
        empty = plistlib.dumps({}).replace(b"<dict/>", b"<dict>\n</dict>")
        (out / "empty.plist").write_bytes(empty)
        executable = launcher(out, args.game)
        with zipfile.ZipFile(out / "portable.zip", "w") as archive:
            for entry in source.infolist():
                if entry.filename == PLAYER:
                    # The exporter reserves this slot for the player. Supply
                    # its actual bytes in the nested signing pass.
                    archive.writestr(entry, b"")
                    archive.writestr("macos_template.app/Contents/MacOS/Launch", executable)
                elif entry.filename == "macos_template.app/Contents/Info.plist":
                    info = source.read(entry)
                    if info.count(b"<string>$binary</string>") != 1:
                        raise RuntimeError("Unexpected Godot template executable key")
                    archive.writestr(entry, info.replace(b"<string>$binary</string>", b"<string>Launch</string>"))
                elif not entry.filename.startswith("macos_template.app/Contents/MacOS/godot_"):
                    archive.writestr(entry, source.read(entry))


if __name__ == "__main__":
    main()
