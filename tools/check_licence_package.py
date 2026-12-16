#!/usr/bin/env python3
"""Fail-capable check for PR #2225 item 3: licence files ship in the package.

Asserts, against the delivered ``betterendisland.hmod``:
  - ``LICENSE``, ``LICENSE-GPL-3.0`` and ``LICENSE-NOTICE.md`` are present at
    the package root;
  - each is byte-identical to the port-root file of the same name;
  - the packaged ``horizon-mod.toml`` declares ``license = "LGPL-3.0-only"``.

Exit 1 with one ``FAIL:`` line per defect (the 0.2.1 package failed on all
counts); exit 0 with ``PASS:`` when the package honours LICENSE-NOTICE.md.
"""
from __future__ import annotations

import sys
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
PORT = HERE.parent
PACKAGE = PORT / "betterendisland.hmod"
LICENCE_FILES = ["LICENSE", "LICENSE-GPL-3.0", "LICENSE-NOTICE.md"]


def main() -> int:
    failures: list[str] = []
    if not PACKAGE.exists():
        print(f"FAIL: package missing: {PACKAGE}")
        return 1
    with zipfile.ZipFile(PACKAGE) as zf:
        names = zf.namelist()
        for name in LICENCE_FILES:
            if name not in names:
                failures.append(f"{name} absent from package entries")
                continue
            packed = zf.read(name)
            source = (PORT / name).read_bytes()
            if packed != source:
                failures.append(f"{name} in package differs from port root")
        manifest = zf.read("horizon-mod.toml").decode("utf-8")
    if 'license = "LGPL-3.0-only"' not in manifest:
        failures.append('horizon-mod.toml omits license = "LGPL-3.0-only"')
    if failures:
        for failure in failures:
            print(f"FAIL: {failure}")
        print(f"FAIL: licence package check ({len(names)} entries, {len(failures)} defects)")
        return 1
    print(
        f"PASS: licence package check ({len(names)} entries: "
        f"{', '.join(LICENCE_FILES)} byte-identical, license declared)"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
