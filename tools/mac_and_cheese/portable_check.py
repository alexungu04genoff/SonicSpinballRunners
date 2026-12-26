"""Verify the ZIP and Godot's ad-hoc seals on Windows. Gatekeeper still needs a Mac."""

import hashlib
import plistlib
from struct import unpack_from


NAMES = {
    "SpinballRunners": "Sonic Spinball Runners - Felix Edition",
    "BumperShot": "Bumper Shot - Felix Debug Edition",
}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def verify_directory(directory, code, slots, identifier):
    """Compare every signed code page and special slot in a CS_CodeDirectory."""
    flags, hashes, name, special, pages, limit, width, algorithm, _, bits = unpack_from(
        ">6I4B", directory, 12
    )
    digest = {1: hashlib.sha1, 2: hashlib.sha256}[algorithm]
    require(flags & 2 and width == digest().digest_size and bits == 12, "Invalid ad-hoc signature")
    require(limit == len(code) and pages == (limit + 4095) // 4096, "Unsigned code or missing pages")
    require(special == 7 and hashes + pages * width == len(directory), "Invalid CodeDirectory size")
    if identifier:
        require(directory[name:].split(b"\0", 1)[0] == identifier.encode(), "Wrong signing identifier")
    for slot in range(1, special + 1):
        start = hashes - slot * width
        expected = digest(slots[slot]).digest() if slot in slots else bytes(width)
        require(directory[start:start + width] == expected, f"Signature slot {slot} mismatch")
    for page in range(pages):
        start = hashes + page * width
        expected = digest(code[page * 4096:(page + 1) * 4096]).digest()
        require(directory[start:start + width] == expected, f"Signature page {page} mismatch")
    return digest(directory).digest()[:20] if algorithm == 2 else None


def verify_slice(binary, cpu, subtype, identifier, resources):
    magic, arch, sub, kind, commands = unpack_from("<5I", binary)
    require((magic, arch, sub, kind) == (0xFEEDFACF, cpu, subtype, 2), "Wrong Mach-O architecture")
    offset = 32
    signature = None
    for _ in range(commands):
        op, size = unpack_from("<II", binary, offset)
        if op == 0x1D:  # LC_CODE_SIGNATURE
            start, length = unpack_from("<II", binary, offset + 8)
            require(start + length == len(binary), "Unexpected data outside Mach-O signature")
            signature = binary[start:]
            code = memoryview(binary)[:start]
        offset += size
    require(signature, "Missing Mach-O signature")
    magic, length, count = unpack_from(">3I", signature)
    require(magic == 0xFADE0CC0 and length <= len(signature), "Invalid embedded signature")
    directories = []
    slots = dict(resources)
    for index in range(count):
        slot, start = unpack_from(">II", signature, 12 + index * 8)
        magic, size = unpack_from(">II", signature, start)
        require(start + size <= length, "Truncated signature")
        blob = signature[start:start + size]
        # Godot emits a SHA-256 and a SHA-1 directory. Read both by magic.
        if magic == 0xFADE0C02:
            directories.append(blob)
        elif slot == 0x10000:
            require(magic == 0xFADE0B01 and size == 8, "Unexpected signing identity")
        else:
            require(slot in (2, 5, 7), "Unexpected signing slot")
            slots[slot] = blob
    if identifier:
        require(plistlib.loads(slots[5][8:]) == {} and slots[7][8:] == b"\x31\x00",
                "Launcher requested entitlements")
    else:
        require(5 not in slots and 7 not in slots, "Player requested entitlements")
    hashes = [verify_directory(d, code, slots, identifier) for d in directories]
    require(len(hashes) == 2 and hashes.count(None) == 1, "Missing SHA-256 or SHA-1 directory")
    return next(h for h in hashes if h)


def verify_executable(data, game, identifier=None, resources=None):
    require(unpack_from(">II", data) == (0xCAFEBABE, 2), "Expected a Universal 2 executable")
    hashes = {}
    for index in range(2):
        cpu, sub, offset, size, alignment = unpack_from(">5I", data, 8 + index * 20)
        require(offset % (1 << alignment) == 0 and offset + size <= len(data), "Bad Mach-O slice")
        binary = data[offset:offset + size]
        if identifier:
            require(b"--main-pack" not in binary, "Release player rejects path overrides")
            for value in (b"MacAndCheese", game.encode(), b"HOME", b"TMPDIR", b"../Resources",
                          NAMES[game].encode(), NAMES[game].encode() + b".pck"):
                require(value + b"\0" in binary, f"Missing launcher constant {value}")
        hashes[cpu] = verify_slice(binary, cpu, sub, identifier, resources or {})
    require(hashes.keys() == {0x01000007, 0x0100000C}, "Missing x86_64 or arm64")
    return set(hashes.values())


def verify_bundle(archive, game):
    name = NAMES[game]
    root = name + ".app/Contents/"
    identifier = "local.macandcheese." + game.lower()
    info = archive.read(root + "Info.plist")
    plist = plistlib.loads(info)
    expected = dict(CFBundleExecutable="Launch", CFBundleName=name, CFBundleIdentifier=identifier,
                    CFBundlePackageType="APPL", NSHighResolutionCapable=True)
    for key, value in expected.items():
        require(plist.get(key) == value, f"Wrong Info.plist {key}")
    require(set(plist["LSArchitecturePriority"]) == {"arm64", "x86_64"}, "Wrong architecture priority")
    seal = archive.read(root + "_CodeSignature/CodeResources")
    records = plistlib.loads(seal)
    files = {f.filename[len(root):]: f for f in archive.infolist() if f.filename.startswith(root)}
    # The stock release player looks up the pack by its own name, including spaces.
    helper = "MacOS/" + name
    require("Resources/" + name + ".pck" in files, "Player basename must match its PCK")
    for path, entry in files.items():
        executable = path in ("MacOS/Launch", helper)
        mode = 0o100755 if executable else 0o100644
        require(entry.create_system == 3 and entry.external_attr >> 16 == mode, f"Bad ZIP mode for {path}")
    verify_executable(archive.read(root + "MacOS/Launch"), game, identifier, {1: info, 3: seal})
    nested = verify_executable(archive.read(root + helper), game)
    player = records["files2"][helper]
    require(player["cdhash"] in nested and
            set(player["requirement"].split(" or ")) == {f'cdhash H"{h.hex()}"' for h in nested},
            "Nested player seal mismatch")
    exempt = {"MacOS/Launch", "Info.plist", "PkgInfo", "_CodeSignature/CodeResources"}
    require(files.keys() - exempt == records["files2"].keys(), "Unexpected or unsealed resources")
    for path, entry in records["files2"].items():
        if path == helper:
            continue
        sha1, sha256 = hashlib.sha1(), hashlib.sha256()
        with archive.open(root + path) as stream:
            while chunk := stream.read(1024 * 1024):
                sha1.update(chunk)
                sha256.update(chunk)
        require(entry["hash"] == sha1.digest() and entry["hash2"] == sha256.digest(),
                f"Resource seal mismatch for {path}")
        if path in records["files"]:
            legacy = records["files"][path]
            require((legacy["hash"] if isinstance(legacy, dict) else legacy) == sha1.digest(),
                    f"Legacy seal mismatch for {path}")
    print(f"{game}: both Universal 2 executables, Unix modes, ad-hoc code pages and resource seals verified")
