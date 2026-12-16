# Licence notice — YUNG's Better End Island, Horizon port

This port is a **data carry** of **YUNG's Better End Island** by
**YUNGNICKYOUNG** and **Acarii**, and it is distributed under the same licence
as the original: the **GNU Lesser General Public License, version 3.0 only**
(LGPL-3.0-only).

## Where the licence was read

| Evidence | What it says |
|---|---|
| `META-INF/neoforge.mods.toml` in `YungsBetterEndIsland-1.21.1-NeoForge-3.1.2.jar` | `license="LGPLv3"` |
| `LICENSE_YungsBetterEndIsland` in the same jar, 7,817 B | the GNU **Lesser** General Public License, Version 3, 29 June 2007, verbatim |
| Modrinth project `2BwBOmBQ` (`yungs-better-end-island`) | `license.id = "LGPL-3.0-only"` |
| `ports/_shared/source-map/atm10-sources.csv` (row `betterendisland`) | `LGPL-3.0-only` |
| `ports/ledger.csv` (row `betterendisland`) | `LGPL-3.0-only`, rank 1 (copyleft) |

The jar wins over every catalogue, and all five agree.

## What this port ships

- `LICENSE` — the jar's own `LICENSE_YungsBetterEndIsland`, **byte-identical**
  (sha256 `7d3a95e5e06978064ed3f8e2b7c8f845e7fd8a405294727cc708f94cb83b8059`).
  The LGPL-3.0 incorporates the GNU GPL-3.0, so that text travels too:
  `LICENSE-GPL-3.0` (34,674 B, sha256 `fb981668…aca6e0`).
- `content/` — the mod's 41 structure templates, two tag files, two lang files
  and its icon, copied byte for byte from the jar (per-file sha256s in
  `carry-manifest.json`).
- The port's own `tools/`, `notes.md`, `FINDINGS.md`, `VALIDATION.md` and
  `README.md`, written for this campaign.

## Copyright

The templates, tags, language files and icon are YUNGNICKYOUNG's and Acarii's
work, © YUNGNICKYOUNG and contributors. They are **not** relicensed by this
port: they remain under the LGPL-3.0-only, and this port's own files are
offered under the same terms so the whole distribution is one licence.

## Obligations this port honours

1. **Complete corresponding source.** The package is data; `content/` *is* the
   source form of what it ships, and `tools/carry_content.py` reproduces it from
   the published jar, whose name, size and hashes are recorded in
   `carry-manifest.json` and `notes.md`.
2. **Notices kept.** The upstream licence text ships as `LICENSE`, this notice
   names the origin, the version and where each fact came from, and every
   converted file is listed by path and sha256.
3. **Changes marked.** The one change this port makes is the *packaging*: the
   files are wrapped in a Horizon `.hmod` (a zip with `horizon-mod.toml`)
   instead of a Java mod jar. No template byte, tag entry or lang string was
   modified; `tools/carry_content.py --check` fails if one differs.
4. **No warranty / no additional restrictions.** The upstream text's warranty
   disclaimer is untouched, and this port adds no term of its own.

## Publishing

Copyleft is publishable: the maintainer's approval covers permissive and
copyleft ports alike (`ARCHITECTURE.md` §8), and this port goes upstream under
the same licence with its source, as a **partial** port: the data half is here,
the features/processors/dragon-fight half is not (see `notes.md` §Gaps).
