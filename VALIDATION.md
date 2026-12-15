# VALIDATION — betterendisland (data half)

Every command below was run in this session, in this tree. Nothing here is a
claim about a run that was not made.

## 1. Licence read before any file was written

```sh
$ python3 ports/tools/precheck-mod.py betterendisland
betterendisland  (YUNG's Better End Island)
  class=content tier=data kind=mech role=core prio=P1 status=pending
  licence=LGPL-3.0-only rank=1 (copyleft) worldgen=True
  verdict: LICENCE UNVERIFIED / CAUTION
    - jar licence NOT read (ledger LGPL-3.0-only); read it before dispatch
```

It exited 2, so the jar was read first (never guessed):

```sh
$ curl -sS 'https://api.modrinth.com/v2/project/2BwBOmBQ/version'   # -> 1.21.1-NeoForge-3.1.2, version id I52NZ1qK
$ curl -sS -L -o ports/_shared/licence-cache/betterendisland-1.21.1-NeoForge-3.1.2.jar \
    'https://cdn.modrinth.com/data/2BwBOmBQ/versions/I52NZ1qK/YungsBetterEndIsland-1.21.1-NeoForge-3.1.2.jar'
HTTP:200 size:398130
$ sha256sum ports/_shared/licence-cache/betterendisland-1.21.1-NeoForge-3.1.2.jar
8005f1ea798d09fc05dad07a21ed1f393a523a718197cdbd37b1ce6d9a17e4a4
$ sha512sum …   # 02923a1a…c95f96, identical to Modrinth's published sha512
$ cat META-INF/neoforge.mods.toml | grep licence
license="LGPLv3"
$ head -12 LICENSE_YungsBetterEndIsland    # GNU LGPL v3, 29 June 2007; 7,817 B

$ cp ports/_shared/licence-cache/betterendisland-1.21.1-NeoForge-3.1.2.jar \
     ports/_shared/licence-cache/YungsBetterEndIsland-1.21.1-NeoForge-3.1.2.jar   # the pack's jar name
$ sha1sum …/YungsBetterEndIsland-1.21.1-NeoForge-3.1.2.jar
832f2c17425debe74a9f267f4136f1a0f0221d19        # = the ATM10 modlist's modrinthHash
$ python3 ports/tools/audit_licences.py --mod betterendisland
betterendisland: AUDITED
  ledger      LGPL-3.0-only (LGPL)
  jar         YungsBetterEndIsland-1.21.1-NeoForge-3.1.2.jar
  declared    LGPLv3
  effective   LGPL rank=1
  matches     True
```

## 2. Inventory (`unzip -l`, 128 entries, 634,504 B)

41 `.nbt` structure templates (310,698 B) — the only data; **0** files under
`data/*/worldgen/**`; 2 tag JSONs; 2 lang files; 45 `.class` files;
`icon.png`, `logo.png`, 2 Catalogue images; `META-INF/`, `pack.mcmeta`,
`LICENSE_YungsBetterEndIsland`. Written to `FINDINGS.md` before any copy.

```sh
$ python3 ports/betterendisland/tools/carry_content.py --list
46 files, 329963 B
{ "checked_against": "/home/adlf/Desktop/horizon/.local/horizon-client/26.3/facts.json",
  "distinct_states": 56, "distinct_blocks": 16, "missing": [] }
```

`missing: []` is the version check: all **56** distinct palette block states the
41 templates use exist verbatim in the pin's 26.3 block table (35,723 states).
**No id and no state needed a rewrite**, so the carry is byte-identical (the
brief's "rewrite only ids the target does not have" case does not arise; the
1.21.1 `minecraft:chain` rename does not appear in this mod).

## 3. The package

```sh
$ python3 ports/betterendisland/tools/carry_content.py
carried 46 files (329963 B) into …/ports/betterendisland/content;
  41 templates, 56 distinct states, 0 missing in 26.3

$ cd ports/betterendisland/content && cargo horizon-mod build
Built ./target/horizon-mod/betterendisland.hmod

$ cp content/target/horizon-mod/betterendisland.hmod .
$ sha256sum betterendisland.hmod
3b52b9ff0d895cca0aeb0d2e6e60010bb6033f61402b4e46faf9633f9e3e3451  betterendisland.hmod

$ cargo horizon-mod check betterendisland.hmod
betterendisland 0.1.0 (mod, API 0.2, both)
  216204 bytes, SHA-256 3b52b9ff…e3451, unsigned
  may add blocks, items, mob effects and entity types to your worlds
  no code: content only, nothing to run
```

Reproducibility: `rm -rf content/target/horizon-mod && cargo horizon-mod build`
printed the **same** sha256 (`3b52b9ff…e3451`); the zip's entries are stamped
1980-01-01 by the tool.

`46 + horizon-mod.toml = 47` entries.

## 4. In-game proof (three legs, one per mode)

Run under a build-slot lease, on the shared pin binaries:
`CTL=ports/_shared/bin/horizon-1d63e0a5/horizon-ctl`,
`GAME=ports/_shared/bin/horizon-1d63e0a5/horizon-client`, prepared 26.3
resources, fresh scratch `HORIZON_HOME`/`XDG_*`, `--headless`, The End.

| Log | Mode | Verdict |
|---|---|---|
| `ports/_shared/evidence/betterendisland/e2e.log` | default (the built `.hmod` as a dev mod) | `PASS` + `EXIT:0` |
| `ports/_shared/evidence/betterendisland/e2e-control.log` | control (no dev mod) | `PASS` + `EXIT:0` |
| `ports/_shared/evidence/betterendisland/e2e-selftest.log` | selftest (one count falsified) | `FAIL` + `EXIT:1` |

Default leg, from the log:

```text
content root: …/.horizon-cache/mod-content/33cc6da02b0b8f18
dragon_immune holds 24 values (vanilla + the mod's 5); the gateway tag holds 4
slab cleared: 0 non-air blocks left
place betterendisland:spawn_platform at 1000 180 1000 -> ["Loaded template \"betterendisland:spawn_platform\" at 1000, 180, 1000"]
  spawn_platform: 290 non-air blocks, {"minecraft:end_stone_brick_stairs":8,"minecraft:end_stone_brick_wall":45,"minecraft:end_stone_bricks":116,"minecraft:obsidian":121}
  spawn_platform: 0 non-air blocks outside its own box
place betterendisland:tower_initial at 1024 180 1000 -> ["Loaded template \"betterendisland:tower_initial\" at 1024, 180, 1000"]
  tower_initial: 3794 non-air blocks, {"minecraft:bell":1,"minecraft:end_stone_brick_slab":115,"minecraft:end_stone_brick_stairs":154,"minecraft:end_stone_brick_wall":207,"minecraft:end_stone_bricks":2909,"minecraft:gray_concrete":65,"minecraft:obsidian":343}
  bell at 1038 200 1014: minecraft:bell[attachment=ceiling,facing=south,powered=false]
place betterendisland:pillar_initial_1 at 1000 180 1024 -> ["Loaded template \"betterendisland:pillar_initial_1\" at 1000, 180, 1024"]
  pillar_initial_1: 1182 non-air blocks, {"minecraft:end_stone_brick_slab":32,"minecraft:end_stone_brick_wall":48,"minecraft:end_stone_bricks":140,"minecraft:obsidian":901,"minecraft:purple_concrete":61}
place betterendisland:gateway at 1044 180 1044 -> ["Loaded template \"betterendisland:gateway\" at 1044, 180, 1044"]
  gateway: 36 non-air blocks, {"minecraft:bedrock":2,"minecraft:end_stone_brick_stairs":8,"minecraft:end_stone_brick_wall":14,"minecraft:end_stone_bricks":4,"minecraft:obsidian":8}
place betterendisland:not_a_template at 1044 180 1044 -> ["There is no template with ID \"betterendisland:not_a_template\""]
  refused, and the gateway box is unchanged
PASS: …
EXIT:0
```

Control leg:

```text
place betterendisland:spawn_platform at 1000 180 1000 -> ["There is no template with ID \"betterendisland:spawn_platform\""]
control: refused, and the box stays empty
PASS: without the content package, …
EXIT:0
```

Selftest leg:

```text
FAIL: spawn_platform: minecraft:obsidian count 121, expected 999 (census {"minecraft:end_stone_brick_stairs":8,"minecraft:end_stone_brick_wall":45,"minecraft:end_stone_bricks":116,"minecraft:obsidian":121})
EXIT:1
```

Why this is a real proof and not a read-out:

- the **exact census** of each box equals the template's own non-air count and
  its per-block breakdown, so a shifted, truncated or state-mangled placement
  fails (the selftest shows the assertion fires on a wrong number);
- the **control** run, same world and seed with no package, refuses the id and
  leaves the same box empty, so the blocks come from the package;
- **0 blocks outside** the 7×22×7 box for `spawn_platform` proves the placement
  geometry the census assumes;
- the bell's read-back state (`attachment=ceiling,facing=south`) proves the
  template's *properties* survive the 1.21.1→26.3 decode, not just its block
  ids;
- the tag check reads the merged `block-tags.json` the game itself builds, and
  proves the mod's 5 `dragon_immune` values are **added** to vanilla's 19 (24
  values, vanilla's `obsidian`/`end_stone`/`bedrock`/`iron_bars` still there).

## 5. Gates

```sh
$ python3 ports/tools/check-e2e-logs.py betterendisland --strict
ok  betterendisland  e2e-control.log   PASS + EXIT:0
ok  betterendisland  e2e-selftest.log  FAIL + EXIT:1
ok  betterendisland  e2e.log           PASS + EXIT:0
logs=3  ok=3  missing-exit=0  bad-exit=0        # exit 0
```

`python3 ports/tools/carry_content.py --check` → `carry is current: 46 files`.

Rust gates (`cargo test`, `cargo clippy`, `cargo fmt`) do not apply: this port
is a data carry with **no Rust source and no `Cargo.toml`** (`AGENT_MOD_STRUCTURE.md`
§0: a content mod is `horizon-mod.toml` + `assets/` + `data/`). `cargo
horizon-mod check` is the package's own gate and is green above.
