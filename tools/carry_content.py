#!/usr/bin/env python3
"""Carry YUNG's Better End Island's data half out of its 1.21.1 NeoForge jar.

The pack jar ships **no** `data/*/worldgen/**`: this mod replaces vanilla's End
features (spike, spawn platform, podium, gateway) from Java and places 41
structure templates. The data half is therefore the templates, the mod's own
block tag, its addition to vanilla's `dragon_immune`, its two lang files and its
icon. This tool copies exactly those files, byte for byte, and records why every
other jar entry was left out, so the carry is reproducible and auditable.

    tools/carry_content.py            # write content/ and carry-manifest.json
    tools/carry_content.py --check    # exit 1 if content/ differs from the jar
    tools/carry_content.py --list     # print the inventory, write nothing

Nothing is reserialised: a JSON file the mod shipped is copied as its own bytes,
and a template is copied as its own gzip stream, so the sha256 of each output is
the sha256 of the jar entry.
"""
from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import os
import struct
import sys
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
PORT = HERE.parent
CAMPAIGN = PORT.parent.parent

DEFAULT_JAR = (
    CAMPAIGN
    / "ports/_shared/licence-cache/betterendisland-1.21.1-NeoForge-3.1.2.jar"
)
DEFAULT_RES = Path(os.environ.get("HORIZON_RES", "/home/adlf/Desktop/horizon/.local/horizon-client/26.3"))

#: The jar this carry was written against, and the hashes Modrinth publishes for
#: it (version I52NZ1qK). A different jar must be carried deliberately, not by
#: accident.
JAR_SHA256 = "8005f1ea798d09fc05dad07a21ed1f393a523a718197cdbd37b1ce6d9a17e4a4"
JAR_SHA512 = (
    "02923a1a97eb81ec13d69bdc6b7e8b36dfb9e6f1a98adfcf103707ec3afde358"
    "31ccd4b210e9b3a9c7662541c38ea593a3d94c12171b4072ea7feafa75c95f96"
)
MODRINTH_VERSION = "I52NZ1qK"

#: What the package carries, with the reason each family is here.
CARRIED = {
    "data/betterendisland/structure/": "structure templates the mod's features place",
    "data/betterendisland/tags/block/": "the mod's own block tag",
    "data/minecraft/tags/block/": "the mod's addition to vanilla's dragon_immune",
    "assets/betterendisland/lang/": "the mod's own strings (config options)",
    "icon.png": "the mod's square 256x256 icon",
}

#: Jar entries deliberately left out, with the reason the manifest records.
SKIPPED = {
    "logo.png": "1200x240 marketing art, not game content and not a square icon",
    "catalogue_icon.png": "Catalogue's launcher page image",
    "catalogue_background.png": "Catalogue's launcher page background",
    "pack.mcmeta": "a data pack's metadata; the .hmod manifest replaces it",
    "LICENSE_YungsBetterEndIsland": "shipped as the port's LICENSE, outside content/",
    "betterendisland.mixins.json": "code mod mixin config, not data",
}


#: Licence texts that must also ship inside the package (PR #2225 item 3):
#: copied byte-identical from the port root into ``content/`` so the
#: ``cargo horizon-mod build`` packer includes them at the package root.
LICENCE_FILES = ["LICENSE", "LICENSE-GPL-3.0", "LICENSE-NOTICE.md"]


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def carried(entry: str) -> bool:
    for prefix, _ in CARRIED.items():
        if entry == prefix or entry.startswith(prefix):
            if entry.endswith("/"):
                return False
            return True
    return False


def skip_reason(entry: str) -> str:
    if entry.endswith("/"):
        return "directory entry"
    if entry in SKIPPED:
        return SKIPPED[entry]
    if entry.startswith("com/") and entry.endswith(".class"):
        return "code: Java class, not data"
    if entry.startswith("META-INF/"):
        return "loader metadata and service files, not content"
    return "not part of the data half"


# --- a minimal NBT reader, enough for a structure template's palette ---------
def _payload(t: int, b: bytes, i: int):
    if t == 1:
        return struct.unpack(">b", b[i : i + 1])[0], i + 1
    if t == 2:
        return struct.unpack(">h", b[i : i + 2])[0], i + 2
    if t == 3:
        return struct.unpack(">i", b[i : i + 4])[0], i + 4
    if t == 4:
        return struct.unpack(">q", b[i : i + 8])[0], i + 8
    if t == 5:
        return struct.unpack(">f", b[i : i + 4])[0], i + 4
    if t == 6:
        return struct.unpack(">d", b[i : i + 8])[0], i + 8
    if t == 7:
        n = struct.unpack(">i", b[i : i + 4])[0]
        i += 4
        return b[i : i + n], i + n
    if t == 8:
        n = struct.unpack(">H", b[i : i + 2])[0]
        i += 2
        return b[i : i + n].decode("utf-8", "replace"), i + n
    if t == 9:
        et = b[i]
        n = struct.unpack(">i", b[i + 1 : i + 5])[0]
        i += 5
        out = []
        for _ in range(n):
            v, i = _payload(et, b, i)
            out.append(v)
        return out, i
    if t == 10:
        out = {}
        while True:
            tt = b[i]
            i += 1
            if tt == 0:
                return out, i
            n = struct.unpack(">H", b[i : i + 2])[0]
            i += 2
            key = b[i : i + n].decode("utf-8", "replace")
            i += n
            out[key], i = _payload(tt, b, i)
    if t == 11:
        n = struct.unpack(">i", b[i : i + 4])[0]
        i += 4
        return list(struct.unpack(">%di" % n, b[i : i + 4 * n])), i + 4 * n
    if t == 12:
        n = struct.unpack(">i", b[i : i + 4])[0]
        i += 4
        return list(struct.unpack(">%dq" % n, b[i : i + 8 * n])), i + 8 * n
    raise ValueError(f"unsupported NBT tag type {t} at byte {i}")


def template_palette(data: bytes) -> dict:
    """A template's `size`, `palette`, `blocks` count and `DataVersion`."""
    raw = gzip.decompress(data)
    name_len = struct.unpack(">H", raw[1:3])[0]
    root, _ = _payload(10, raw, 3 + name_len)
    palette = [
        {"name": p["Name"], "properties": p.get("Properties", {})}
        for p in root.get("palette", [])
    ]
    counts: dict[str, int] = {}
    for block in root.get("blocks", []):
        name = palette[block["state"]]["name"]
        counts[name] = counts.get(name, 0) + 1
    return {
        "size": root.get("size"),
        "data_version": root.get("DataVersion"),
        "palette": palette,
        "blocks": len(root.get("blocks", [])),
        "entities": len(root.get("entities", [])),
        "block_counts": counts,
        "non_air": sum(v for k, v in counts.items() if k != "minecraft:air"),
    }


def state_audit(templates: dict[str, dict], facts: Path) -> dict:
    """Check every palette state against the pin's 26.3 block table."""
    if not facts.is_file():
        return {"checked_against": str(facts), "skipped": "no 26.3 facts.json at that path"}
    table: dict[str, set[tuple]] = {}
    for row in json.loads(facts.read_text())["states"]:
        props = tuple(sorted(row[4].get("properties", {}).items()))
        table.setdefault(row[0], set()).add(props)
    missing, seen = [], set()
    for info in templates.values():
        for entry in info["palette"]:
            key = (entry["name"], tuple(sorted(entry["properties"].items())))
            if key in seen:
                continue
            seen.add(key)
            if entry["name"] not in table:
                missing.append({"block": entry["name"], "why": "block id not in 26.3"})
            elif key[1] not in table[entry["name"]]:
                missing.append(
                    {
                        "block": entry["name"],
                        "properties": dict(key[1]),
                        "why": "state not in 26.3",
                    }
                )
    return {
        "checked_against": str(facts),
        "distinct_states": len(seen),
        "distinct_blocks": len({k[0] for k in seen}),
        "missing": missing,
    }


def build(jar: Path, facts: Path) -> tuple[dict[str, bytes], dict]:
    data = jar.read_bytes()
    digest, digest512 = sha256(data), hashlib.sha512(data).hexdigest()
    if digest != JAR_SHA256:
        raise SystemExit(
            f"{jar.name}: sha256 {digest} is not the carried jar's {JAR_SHA256}"
        )
    if digest512 != JAR_SHA512:
        raise SystemExit(f"{jar.name}: sha512 does not match Modrinth's")
    files: dict[str, bytes] = {}
    skipped, size = [], 0
    with zipfile.ZipFile(jar) as z:
        for entry in sorted(z.namelist()):
            if carried(entry):
                payload = z.read(entry)
                files[entry] = payload
                size += len(payload)
            else:
                skipped.append({"path": entry, "reason": skip_reason(entry)})
    templates = {
        path: template_palette(payload)
        for path, payload in files.items()
        if path.startswith("data/betterendisland/structure/")
    }
    audit = state_audit(templates, facts)
    manifest = {
        "jar": {
            "file": jar.name,
            "size": len(data),
            "sha256": digest,
            "sha512": digest512,
            "modrinth_version": MODRINTH_VERSION,
            "mod_version": "1.21.1-NeoForge-3.1.2",
            "jar_license": "license=\"LGPLv3\"; LICENSE_YungsBetterEndIsland = LGPL v3 text",
        },
        "carried_bytes": size,
        "carried": [
            {"path": path, "size": len(payload), "sha256": sha256(payload)}
            for path, payload in sorted(files.items())
        ],
        "template_families": {
            "templates": len(templates),
            "data_versions": sorted(
                {str(info["data_version"]) for info in templates.values()}
            ),
            "sizes": {
                Path(path).name: info["size"] for path, info in sorted(templates.items())
            },
            "non_air_blocks": {
                Path(path).name: info["non_air"] for path, info in sorted(templates.items())
            },
        },
        "state_audit": audit,
        "skipped": skipped,
    }
    return files, manifest


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--jar", type=Path, default=DEFAULT_JAR)
    parser.add_argument("--out", type=Path, default=PORT / "content")
    parser.add_argument(
        "--manifest", type=Path, default=PORT / "carry-manifest.json"
    )
    parser.add_argument("--facts", type=Path, default=DEFAULT_RES / "facts.json")
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--list", action="store_true")
    args = parser.parse_args()

    if not args.jar.is_file():
        print(f"missing jar: {args.jar}", file=sys.stderr)
        return 2
    files, manifest = build(args.jar, args.facts)
    text = json.dumps(manifest, indent=1) + "\n"

    if args.list:
        for path, payload in sorted(files.items()):
            print(f"{sha256(payload)}  {len(payload):7d}  {path}")
        print(f"{len(files)} files, {manifest['carried_bytes']} B")
        print(json.dumps(manifest["state_audit"], indent=1))
        return 0

    if args.check:
        drift = []
        for path, payload in sorted(files.items()):
            target = args.out / path
            if not target.is_file():
                drift.append(f"missing {path}")
            elif target.read_bytes() != payload:
                drift.append(f"differs {path}")
        for name in LICENCE_FILES:
            target = args.out / name
            source = PORT / name
            if not target.is_file():
                drift.append(f"missing licence file {name} in content/")
            elif not source.is_file() or target.read_bytes() != source.read_bytes():
                drift.append(f"licence file {name} in content/ differs from port root")
        if not args.manifest.is_file():
            drift.append(f"missing {args.manifest}")
        elif args.manifest.read_text() != text:
            drift.append(f"differs {args.manifest.name}")
        if drift:
            print("carry drift:", file=sys.stderr)
            for line in drift:
                print(f"  {line}", file=sys.stderr)
            return 1
        print(f"carry is current: {len(files)} files, manifest {sha256(text.encode())[:16]}")
        return 0

    for path, payload in sorted(files.items()):
        target = args.out / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(payload)
    for name in LICENCE_FILES:
        target = args.out / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes((PORT / name).read_bytes())
    args.manifest.write_text(text)
    print(
        f"carried {len(files)} files ({manifest['carried_bytes']} B) into {args.out};\n"
        f"  {manifest['template_families']['templates']} templates, "
        f"{manifest['state_audit'].get('distinct_states', '?')} distinct states, "
        f"{len(manifest['state_audit'].get('missing', []))} missing in 26.3"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
