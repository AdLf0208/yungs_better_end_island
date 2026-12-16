# YUNG's Better End Island — Horizon port (data half)

A **content** Horizon package (`betterendisland.hmod`, API 0.2) carrying the
data half of YUNG's Better End Island: **41 structure templates** for the End
arena, the mod's own block tag, its addition to vanilla's `dragon_immune`, its
language files and its icon.

- Upstream: YUNG's Better End Island `1.21.1-NeoForge-3.1.2` by YUNGNICKYOUNG
  and Acarii (Modrinth project `2BwBOmBQ`).
- Licence: **LGPL-3.0-only** — see `LICENSE`, `LICENSE-GPL-3.0` and
  `LICENSE-NOTICE.md`.
- Port version: `0.2.2` (the package's own version; the upstream version is in
  `notes.md`).
- Pin: Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`, mixins
  `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game `26.3` (re-cut from the
  `0b14f8a`-era 0.2.0 package on 2026-12-15; content-only, so the package
  manifest itself carries no pin field).

## What it does in a world

The templates decode and place: `/place template betterendisland:tower_initial`
builds the arena tower exactly as the jar saved it, and the mod's
`dragon_immune` additions keep the End's arena blocks out of the dragon's
destruction list.

## What it does **not** do (yet)

The mod's gameplay is code, and this package carries none of it:

- the four replacement End **features** (spike, spawn platform, podium, gateway)
  that place these templates are Java, not data — the jar ships **no**
  `data/*/worldgen/**` at all;
- the three **structure processors** that turn the templates' placeholders
  (purple/orange/magenta concrete, terracotta, gray and red concrete) into
  obsidian, bedrock and the end portal;
- the **dragon-fight rewrite**, `/end_island reset`, and the six config options.

So in a normal End, nothing generates these templates and a hand-placed template
shows its placeholders. That is the recorded gap, not an accident — see
`notes.md` §Gaps and `FINDINGS.md` §5.

## Building and checking

```sh
cd content && cargo horizon-mod build          # content/target/horizon-mod/betterendisland.hmod
python3 tools/notice.py content/target/horizon-mod/betterendisland.hmod  # add LICENSE* (root files are not packed for content mods)
cargo horizon-mod check betterendisland.hmod   # 50 entries, content only
python3 tools/carry_content.py --check         # content/ still matches the jar
```

The build is deterministic (the same sha256 on a rebuild).

## Verifying in game

```sh
MODE=default  tools/e2e.sh   # placements + censuses + tag tables  -> PASS, EXIT:0
MODE=control  tools/e2e.sh   # no dev mod: the template is unknown  -> PASS, EXIT:0
MODE=selftest tools/e2e.sh   # one expected count falsified         -> FAIL, EXIT:1
```

Logs from the recorded run are in `ports/_shared/evidence/betterendisland/`.
