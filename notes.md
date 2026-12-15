# betterendisland — YUNG's Better End Island (data half)

- **Class / tier:** `content` / `data` (ledger row 63) — so the approach from
  `horizon/docs/modpacks.md` §4 is a **carry-over**, not an agent port; no
  behaviour code is written for a `data` tier mod. This slice is the carry.
- **Licence:** LGPL-3.0-only, **rank 1** (copyleft; publishable under the same
  licence with corresponding source). Read from the jar, not from the ledger.
- **Pin:** Horizon `1d63e0a5a37a7a708eb0b32b49bf0dfeb28ed8a9`, mixins
  `5a64af938ec86b00d53d16a408aabc0038fb3e57`, game `26.3`
  (`compatibility.json` records them; the e2e used the shared pin binaries in
  `ports/_shared/bin/horizon-1d63e0a5`).
- **Package:** `betterendisland.hmod`, 216,203 B, 47 entries, sha256
  `93c7105f41889c4a392ea9ec0b035a484e46cb5fa3f736c7409f21cba315cdcf` (rebuilt at
  port version 0.2.0 on 2026-11-18), `cargo horizon-mod check` green,
  `no code: content only`.
- **Upstream:** YUNG's Better End Island `1.21.1-NeoForge-3.1.2` (Modrinth
  project `2BwBOmBQ`, version `I52NZ1qK`), authors YUNGNICKYOUNG and Acarii.

## Slice boundary (slice 1 — the data half)

**Carried (46 files, 329,963 B; per-file sha256 in `carry-manifest.json`):**

| What | Path | Count |
|---|---|---:|
| Arena structure templates | `data/betterendisland/structure/*.nbt` | 41 |
| The mod's own block tag | `data/betterendisland/tags/block/end_gateway_cannot_place_player_on.json` | 1 |
| Addition to vanilla's `dragon_immune` | `data/minecraft/tags/block/dragon_immune.json` | 1 |
| Lang (config strings) | `assets/betterendisland/lang/{en_us,ru_ru}.json` | 2 |
| Icon (256×256) | `icon.png` | 1 |

Every file is **byte-identical** to its jar entry. `tools/carry_content.py` does
the copy from an explicit list; `--check` fails on any drift. Nothing was
reserialised, so the 1.21.1 gzip NBT streams and their `DataVersion 3955` travel
as they are (the template reader ignores `DataVersion`; block ids and states are
what matter, and those were audited — below).

**Not carried, with reasons (the tool records all 82 skipped entries):**
`logo.png` (1,200×240 launch art), `catalogue_icon.png` /
`catalogue_background.png` (Catalogue's launcher page), `pack.mcmeta` (a data
pack's), the 45 `.class` files, `betterendisland.mixins.json`, `META-INF/`,
`LICENSE_YungsBetterEndIsland` (shipped as the port's `LICENSE` instead).

## Licence (evidence, in the order it was read)

1. `python3 ports/tools/precheck-mod.py betterendisland` exited **2**
   (`LICENCE UNVERIFIED`), so the jar was fetched and read before writing.
2. `META-INF/neoforge.mods.toml`: `license="LGPLv3"`.
3. `LICENSE_YungsBetterEndIsland` (7,817 B): the GNU **Lesser** GPL v3 text,
   verbatim. Copied byte-identical to `LICENSE`
   (sha256 `7d3a95e5e06978064ed3f8e2b7c8f845e7fd8a405294727cc708f94cb83b8059`).
4. `LICENSE-GPL-3.0` (34,674 B) travels with it: LGPL-3.0 incorporates the GPL
   by reference, so the complete corresponding licence is the pair.
5. `LICENSE-NOTICE.md` records the origin, the version, both texts, the
   obligations and the one change this port makes (packaging only).
6. Modrinth reports `LGPL-3.0-only`; the source map and the ledger agree.

Jar evidence kept at
`ports/_shared/licence-cache/betterendisland-1.21.1-NeoForge-3.1.2.jar`
(398,130 B, sha256 `8005f1ea…e4a4`, sha512 `02923a1a…c95f96` — both match
Modrinth's published hashes), plus a byte-identical copy under the pack's own
jar name, `YungsBetterEndIsland-1.21.1-NeoForge-3.1.2.jar`
(sha1 `832f2c17425debe74a9f267f4136f1a0f0221d19`, the ATM10 modlist's
`modrinthHash`, so it is the pack's exact build). The campaign's audit reads
that copy:

```sh
$ python3 ports/tools/audit_licences.py --mod betterendisland
betterendisland: AUDITED
  ledger      LGPL-3.0-only (LGPL)
  jar         YungsBetterEndIsland-1.21.1-NeoForge-3.1.2.jar
  declared    LGPLv3
  effective   LGPL rank=1
  matches     True
```

## Version rewrites: none, and why that is a fact and not a guess

The templates bring 16 block ids and **56 distinct block states**. Each state
was compared with the pin's 26.3 block table (`facts.json`: 35,723 states):
**0 missing** (`carry-manifest.json` → `state_audit.missing == []`, reproduced by
`tools/carry_content.py --list`). So no id and no property was rewritten, and no
file differs from the jar. The one 1.21.1→26.3 block rename this campaign has
had to apply elsewhere (`minecraft:chain` → `minecraft:iron_chain`) does not
occur in this mod: its metal is `iron_bars`.

## How the End differs from every Overworld structure mod here

This is the question the brief asks, and the answer shapes the port:

- The End's central island is **not a structure**. At the pin it is a feature
  pipeline: `data/minecraft/worldgen/feature/end_spike.json` ships
  `"spikes": []` and the list is computed at runtime from the level seed
  (`SpikeFeature.getSpikesForLevel`; the pin's
  `horizon_world::worldgen::end_spike::spikes_for_seed`), while `end_platform`,
  `end_podium_active` / `end_podium_inactive` and `end_gateway_return` are
  features, and the crystals are placed by the dragon fight
  (`crates/horizon-client/src/game/dragon.rs`).
- The End's only structure set is `minecraft:end_cities` (outer islands, with
  `minecraft:end_city`). There is **no** `worldgen/structure`,
  `worldgen/structure_set` or `worldgen/template_pool` under the central
  island.
- **So no structure set needs extra data, and adding one would be wrong**: it
  would put an invented structure beside the arena instead of rebuilding the
  arena. The mod's own jar agrees — it ships **zero** `data/*/worldgen/**` files.

That is why the in-game proof here is **template decode + placement**
(`/place template`, which goes through the same `StructureTemplateManager`
reader and `StateTransforms` worldgen uses) rather than `/locate structure`, and
why the generation half is a code gap (below), not a data gap.

## Gaps (the code half — deliberately not in this package)

| # | Gap | Where it would live | Why it is not data |
|---|---|---|---|
| 1 | Four replacement End features: `BetterSpikeFeature`, `BetterEndSpawnPlatformFeature`, `BetterEndPodiumFeature`, `BetterEndGatewayFeature` (mixin HEAD/cancellable into vanilla's `SpikeFeature`/`EndPlatformFeature`/`EndPodiumFeature`/`EndGatewayFeature`) | the pin's feature dispatch (`horizon-world/src/worldgen/feature.rs`) — *not* the SDK's `StructuresRegistrar`, which registers `worldgen/structure` types | the placement, rotation, template choice and re-summon rules are Java logic |
| 2 | Three structure processors: `BlockReplaceProcessor` (placeholder→arena), `ObsidianProcessor` (obsidian/crying-obsidian randomisation by dragon kills), `DragonEggProcessor` | a native processor list, or an equivalent of the carried `horizon:pick`/`rule` processors | the mod registers processor **types** in code; the templates keep their placeholders (purple/orange/magenta/gray/red concrete) |
| 3 | Dragon-fight rewrite (`EndDragonFightMixin` 504 lines, `DragonRespawnStage`, `ExtraFightData`, `PrimaryLevelDataMixin`), the bell sound, egg-on-resummon | `game/dragon.rs` at the pin | fight state and stage machine, plus `level.dat` state |
| 4 | `/end_island reset [forceNewPortalPos]` (permission 2) | a native command | code |
| 5 | Six config options (`resummonedDragonDropsEgg`, `useVanillaSpawnPlatform`, `useVanillaEndGateways`, `spawnCentralTowerInitially`, `spawnCentralTowerOnResummon`, `playBellSound`) | config dir at the pin | code |

Consequence a user sees today: the templates load and place, but a normal End
still generates vanilla's island, because nothing calls them. Recorded in the
ledger as a partial port; the row is the orchestrator's to change.

**What the pin does offer a later code slice:** `native_structure_template(id,
at, rotation, mirror)` (`docs/native-mods.md` §"Structure templates") reads a
template *without placing it* and looks it up exactly where this carry puts it —
"the game's **and the content mods'** (`data/<namespace>/structure/`)" — then a
bundle can place the blocks with `native_set_block`. So gap 1 is closeable
today for the *placement* half (a spike/platform/podium rebuild driven from a
hook), while the feature-type registration and the three processors stay open.
That is the recommended next slice.

**Observation, not a defect:** the jar's two lang files use the *Fabric*
autoconfig key namespace (`text.autoconfig.betterendisland-fabric-1_21.*`) even
in the NeoForge build, so on NeoForge those strings are dead. They are carried
verbatim (they are the mod's own text and a config slice will want them); a
config slice must supply its own labels. Nothing was changed.

## Upstream analysis

- Repo `https://github.com/yungnickyoung/YUNGs-Better-End-Island`, read at
  commit `f0601ad12569ee9ca157d2222ed3bc1589d6e5fa` ("v3.1.2 version bump",
  2025-03-13) — the source of the installed jar. Clone deleted after
  `FINDINGS.md` was written. Areas read: `world/feature/*` (the four
  replacement features), `world/processor/*` (the three processors),
  `world/util/*`, `mixin/EndDragonFightMixin` + `world/DragonRespawnStage`,
  `module/ConfigModule`, `command/EndIslandCommand`, and the jar's resource
  tree.
- Behaviour extracted (not translated): template choice by fight count and
  spike height, placement heights (top at y=60, bottom 67 below), the
  placeholder blocks each processor targets, the config defaults, and the
  dragon-fight stages. See `FINDINGS.md` §2.
- Nothing from the Java was copied: the port ships data only, and the data is
  the mod's own files.

## Content-format check (2026-11-18)

Publishing-format pass over the same carry: no behaviour change, no Rust, no hooks. The manifest
(`content/horizon-mod.toml`) is bumped to `version = "0.2.0"` (and the stale `(0.1.0)` in its comment
updated); every other field and comment is unchanged. `LICENSE`, `LICENSE-GPL-3.0` and
`LICENSE-NOTICE.md` stay at the port root (the content fence does not take a licence path inside the
package).

- **Carry re-checked against `YungsBetterEndIsland-1.21.1-NeoForge-3.1.2.jar`:**
  `python3 tools/carry_content.py --check` → **`carry is current: 46 files, manifest 6389728c859cb572`**
  (`_shared/evidence/betterendisland/carry-check.log`). Carried **46** jar files: **46 byte-identical,
  0 differ** — the templates are copied as their own gzip streams, the tags and lang as their own
  bytes, so there is no 26.3 conversion in this package at all. No jar entry was dropped.
- **Package rebuilt** with the campaign tool (`cargo horizon-mod build` in `content/`) twice: the
  builds are byte-identical, and the delivered `betterendisland.hmod` (port root) is **216,203 B**,
  SHA-256 `93c7105f41889c4a392ea9ec0b035a484e46cb5fa3f736c7409f21cba315cdcf`, **47 entries**
  (46 carried files + `horizon-mod.toml`).
- **Gates:** `cargo horizon-mod check betterendisland.hmod` → `betterendisland 0.2.0 (mod, API 0.2,
  both)` … `no code: content only, nothing to run`, exit 0. `cargo horizon-mod fits … --build nightly`
  answers *"… is a content mod, with no code to check against a build; `fits` doesn't apply."* and
  exits **2** — the tool's "not applicable" status for a content-only package, not a failure.
- **Licence unchanged: LGPL-3.0-only, rank 1 (copyleft)** — read from the jar's
  `META-INF/neoforge.mods.toml` (`license="LGPLv3"`) and its LGPLv3 text (`LICENSE`); publishable
  under the same licence with the complete corresponding source, and no separate asset licence.

### In-game leg — Nightly `0b14f8a` + launcher 0.2.78 (2026-11-18)

Run on the plain client the launcher exports at the SDK pin
(`~/.cache/horizon-e2e/0b14f8a/control/horizon-client`), with the port's own
package as `--dev-mod` and `tools/e2e.sh` in a build-slot lease, scratch under
`~/.cache/horizon-e2e/`:

- **Default: PASS + `EXIT:0`** (`_shared/evidence/betterendisland-e2e/e2e-launcher.log`):
  `PASS: the package's tag tables merge into the game's, and four templates (spawn_platform 290, tower_initial 3794, pillar_initial_1 1182, gateway 36 non-air blocks) place in The End with exact censuses, a bell state read back as attachment=ceiling facing=south, the pillar's 61 purple_concrete placeholders carried unprocessed, and an unknown id refused`, `EXIT:0`.
- **Control (no `--dev-mod`, `CONTROL_FAIL=1`): fails as required**
  (`…-control.log`): `place template betterendisland:spawn_platform -> There is
  no template with ID "betterendisland:spawn_platform"` → `FAIL: control: …` →
  `EXIT:1`.
- **`tools/e2e.sh` changes for this engine** (no assertion removed): scratch and
  socket honour `E2E_TMP`; `CONTROL_FAIL=1` was added for the control leg (launch
  without `--dev-mod`, probe the package's template, require the unknown-template
  refusal and exit 1).

## Verification (full transcript: `VALIDATION.md`, logs: `ports/_shared/evidence/betterendisland/`)

| Check | Result |
|---|---|
| `cargo horizon-mod build` (twice) | same sha256 both times — deterministic |
| `cargo horizon-mod check betterendisland.hmod` | green, `no code: content only`, 47 entries |
| `tools/carry_content.py --check` | `carry is current: 46 files` |
| e2e `MODE=default` | `PASS` + `EXIT:0` — 4 templates placed with exact censuses, bell state read back, tag tables merged, unknown id refused |
| e2e `MODE=control` (no dev mod) | `PASS` + `EXIT:0` — the same id is an unknown template and the box stays empty |
| e2e `MODE=selftest` (wrong expected count) | `FAIL` + `EXIT:1` — the census assertion is live |
| `ports/tools/check-e2e-logs.py betterendisland --strict` | exit 0 (3/3 ok) |

Rust gates do not apply: this port has no Rust source and no `Cargo.toml`
(§0 of `AGENT_MOD_STRUCTURE.md` — a content mod is `horizon-mod.toml` +
`assets/` + `data/`); `cargo horizon-mod check` is its own gate.

## What the next worldgen port must know

1. **Read the jar's `data/` before believing the brief's shape.** This mod is
   `class=content, tier=data` yet ships *no* worldgen JSON: its structures are
   replaced vanilla **features**. A brief that asks for "the structure set" is
   wrong for it — say so and carry what exists.
2. **`/place template` is the right in-game probe for a data-only structure
   mod** at this pin: it reads `data/<ns>/structure/<path>.nbt` from the mod
   content root (`mod_content` writes the mod's templates to
   `worldgen/structure/<ns>/<path>.nbt` in a resource-root overlay), and the
   census is exact, so a shifted or partial placement fails.
3. **Audit palette states against `.local/horizon-client/26.3/facts.json`**
   before claiming "no rewrites": it is 35,723 states and answers it in a second.
4. **A content `.hmod` may hold `icon.png` at its root** (the `cargo
   horizon-mod` tool packs it) and `data/minecraft/tags/block/*.json` additions;
   tags merge, they do not replace.
5. **`/fill` is capped at 32,768 blocks per command** at this pin, and
   `ctl blocks` is capped the same way — slice both.
6. **The End's arena is features, not structures**, so the SDK's
   `StructuresRegistrar` does not reach it; a faithful code slice must extend
   the feature dispatch (and the processors), which is upstream-shaped work.

## Gate re-check (2026-11-25) — `blocked(no-feature-dispatch)`

The four remaining code families (gaps 1–4 above: the replacement spike /
spawn-platform / podium / gateway features) were gated against SDK `0a875da`
before any code was written. **The gate is absent**, so this slice stops as an
evidence-only `blocked(no-feature-dispatch)` result; the package stays the
byte-identical 0.2.0 data carry (216,203 B, sha
`93c7105f…15cdcf`) and no version was bumped.

- `surface.json`: no `register_*feature*`, `feature_registrar`,
  `configured_feature`, `feature_dispatch`, `SpikeFeature`, `end_spike`,
  `EndPlatformFeature`, `EndPodiumFeature` or `EndGatewayFeature` entry at all
  (grep exit 1). The only `feature` hook is `block_grow_feature`
  (sapling/azalea/mushroom growth); the only End-adjacent hooks are
  `dragon_egg_form`, `player_teleport_end_gateway` (travel through an existing
  gateway) and the respawn hooks — none fires at feature placement.
- The api-source `crates/` contain no feature registration/dispatch symbol.
- The worldgen registrars that do exist are `StructuresRegistrar::
  add_structure_type` (for `worldgen/structure` types, not features) and
  `BiomeModifiersRegistrar::declare_biome_modifier` (`add_features` appends
  placed features to biome generation steps). Neither can replace or cancel
  the vanilla End island's spike/platform/podium/gateway feature dispatch, and
  this jar ships zero `data/*/worldgen/**` files to carry.
- Verbatim evidence: `ports/_shared/evidence/betterendisland/gate-feature-dispatch.log`.

Re-check this row at the first pin whose surface adds a feature-type registrar
or an End-feature dispatch hook; a pin delta is the only thing that unblocks it.

Skills (gate slice): superpowers/using-superpowers, brainstorming, writing-plans,
test-driven-development, systematic-debugging, verification-before-completion;
BeautifulRust/rust-best-practices, rust-review, rust-port (loaded per the gate;
no Rust was written and no build/e2e was run, so the hand-back checks do not apply).

Skills: superpowers/using-superpowers, brainstorming, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices, rust-port (no Rust source in this slice: the packaged artefact is data, so `cargo fmt`/`clippy`/`test` do not apply; the package gate `cargo horizon-mod check` is green)

## Recut 0.2.0 -> 0.2.1 at Horizon 7ec3f5b (2026-12-15)

Recut-only slice (owner queue repopulation, oldest owned untouched mods).
No behaviour change, no scope growth, no data-byte change. Full gate log:
`ports/_shared/evidence/betterendisland/repin-7ec3f5b/audit-gate.log`
(written before any edit/build/test/e2e).

- **Pin established at gate.** The package manifest
  (`content/horizon-mod.toml`) carries **no `[native]` pin field at all**
  (content-only); `compatibility.json` still named the original slice pin
  `1d63e0a5…`/`5a64af93…`, while the delivered 0.2.0 package was built and
  re-proven at SDK `0b14f8a` (2026-11-18 sections above). Frozen package
  measured before the flip: 216,203 B, sha256
  `93c7105f41889c4a392ea9ec0b035a484e46cb5fa3f736c7409f21cba315cdcf`,
  47 entries. `uses.json`: absent (no native module).
- **Registry main verified via API before the bump** (GitLab project
  89912220, `mods/betterendisland.toml` on `main`): `kind = "mod"`,
  `owners = ["AdLf0208"]`, exactly one version record — 0.2.0 with the
  frozen sha above. **0.2.1 was unused.** Registry versions untouched by
  this slice; publication (an Update) is the orchestrator/publisher step.
- **Per-surface verdicts vs 7ec3f5b** (`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`,
  mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.109;
  `package_format` 6 and `content_api` "0.2" unchanged across
  0b14f8a -> 11cd443 -> 7ec3f5b; surface hooks 854 / handles 2031 /
  types 1934 / traits 244 / functions 70 / macros 4 / parts 6 /
  capabilities 12 / behaviours 3): manifest fields present; capability
  `registries` present; 41 `.nbt` templates and the 26.3 tag files present
  (proven in game below). Hooks/handles/types/traits/functions/macros/
  parts/behaviours: **none used** (zero code, zero `Cargo.toml`). Every
  enumerated breaking item — `entity_inside` both-sides, `living_breathe`
  `[air, max]`, `server_list_ping` address v2, `Block.scaffolding_collision`
  / `attachment_direction`, `GeneralEntityCategory` variants,
  `SceneBlock.light`, `SpecialModelPart.item_transform`, `PoseOp` Rotate,
  Datapack List/Object — verdict: **not touched** (grep over content/,
  tools/ and manifests: no hits). Newly present at this pin
  (`Registrar::register_feature_type`, `FeaturesRegistrar::add_feature_type`,
  `FeatureType`/`FeaturesRegistrar`/`FeatureContext`): present but unused
  in this recut; see Next slice.
- **Adaptations (the whole list).** Version 0.2.0 -> **0.2.1** in
  `content/horizon-mod.toml` (comment line updated with it);
  `compatibility.json` flipped to 7ec3f5b + `e59da909…` + shared binaries
  `horizon-7ec3f5b` with `source_sha256` recomputed at the pin checkout
  (`game/mods.rs` moved to `game/runtime/hot_paths/mods.rs` at this pin);
  `tools/e2e.sh` default CTL/GAME flipped `horizon-11cd443` ->
  `horizon-7ec3f5b` (assertions untouched); README pin/version lines
  updated. **Zero bytes changed in the 46 carried data/asset files**
  (`carry_content.py --check` still `carry is current: 46 files, manifest
  6389728c859cb572`).
- **Package.** `betterendisland.hmod` (port root): **216,203 B, sha256
  `7a95873b3e286b8c45cca8e12f3747d392b03935ee2c2cf71e8efeac95f1d34c`**,
  47 entries, internal version 0.2.1. Built twice forwarded
  (`BUILD_LOCAL` unset, bare PATH `cargo horizon-mod`, remote slots):
  byte-identical both times. `cargo horizon-mod check` forwarded exit 0
  (`betterendisland 0.2.1 (mod, API 0.2, both)`, `no code: content only`);
  `fits --build 7ec3f5b46c…` forwarded: content mod, fits doesn't apply,
  exit 2 (the tool's not-applicable status, same as at 0b14f8a);
  `verify-sdk-package.py` 1/1 exit 0. Unit/clippy/fmt: not applicable —
  no Rust source exists in this port (the verifier itself skips them for
  content-only packages).
- **Placement.** Queue-check first: local slots 5/5 running with 7–16
  waiting throughout, no orphan betterendisland lease. Compile steps
  forwarded first (above). E2e legs: the runner kept them local by design
  each leg (`e2e.sh runs the shared game binary, which needs this box's
  glibc` — shared-binary guard) with
  `HORIZON_LAUNCHER_OVERRIDE=ports/_shared/bin/launcher-pinbuilt-7ec3f5b/horizon-launcher`
  in env; a first forwarded attempt run from the wrong cwd exited 127
  before any assertion (`forwarded-attempt-cwd.log`, preserved) and was
  superseded by the correctly-invoked legs. Tier G: skipped — the brief
  names no repo+workflow (hosted e2e at this pin is blocked upstream in
  any case; AGENTS.md operational status).

### In-game re-proof on the new bytes (all legs in `repin-7ec3f5b/`)

| Leg | Log | Parsed evidence |
|---|---|---|
| L1 default | `e2e-7ec3f5b-default.log` | `PASS` + `EXIT:0`: merged `dragon_immune` holds 24 values (vanilla + the mod's 5), gateway tag holds exactly 4; slab cleared 0; spawn_platform 290 = obsidian 121, end_stone_bricks 116, wall 45, stairs 8, 0 outside; tower_initial 3794 = bricks 2909, obsidian 343, wall 207, stairs 154, slab 115, gray_concrete 65, bell 1, bell state `attachment=ceiling,facing=south,powered=false`; pillar_initial_1 1182 = purple_concrete 61 placeholders unprocessed; gateway 36 = bedrock 2; unknown id `betterendisland:not_a_template` refused `There is no template with ID`, box unchanged |
| L2 control (no `--dev-mod`) | `e2e-7ec3f5b-control.log` | `PASS` + `EXIT:0`: `spawn_platform` refused `There is no template with ID`, box stays empty |
| L3 selftest | `e2e-7ec3f5b-selftest.log` | `FAIL` + `EXIT:1`: obsidian count 121, expected 999 — census assertion live |
| L4 CONTROL_FAIL=1 | `e2e-7ec3f5b-controlfail.log` | `FAIL` + `EXIT:1`: without `--dev-mod` the probe reports the unknown template |

No screenshot leg exists in this harness (`--headless`, no rendered
output claimed). No flakes: every leg passed/failed exactly as designed
on its first correctly-invoked run; assertions were not weakened.

### Coverage (unchanged behaviour, re-proven)

| Jar family | State |
|---|---|
| 41 structure templates | tested: 4 placed with exact censuses (L1); all 41 byte-identical to the jar (`carry-check`) with the 56-state 26.3 audit still 0 missing; the other 37 are not individually placed by the harness (historical scope, unchanged) |
| Block tags (`dragon_immune` addition, gateway tag) | tested: merged table exact (L1) |
| Lang files | carried verbatim; dead Fabric-autoconfig namespace upstream (see above) — no in-game string assertion exists or was added |
| Recipes / loot / registries of new blocks or items | none in the jar (0 files) — nothing to prove |
| Replacement End features, processors, dragon fight, `/end_island`, config (gaps 1–5 above) | not ported (unchanged). The 2026-11-25 `blocked(no-feature-dispatch)` gate was measured at `0a875da`; at 7ec3f5b a feature registrar exists — re-gate is the next slice, not assumed here |

### Gates and changelog

- `python3 ports/tools/check-e2e-logs.py betterendisland --strict` —
  **exit 0** (7/7 ok: 3 historical + 4 new legs).
- `python3 ports/tools/check-slice.py betterendisland --strict` —
  **exit 1, structural**: the tool hard-codes a port-root
  `horizon-mod.toml` with a `[native]` pin; this content-only port's
  manifest lives in `content/` with no pin field by design, so the tool
  returns `no horizon-mod.toml` before checking the (present) repin
  evidence dir, ladder logs and notes. Disclosed, not worked around.
- Changelog 0.2.1: Re-cut at Horizon 7ec3f5b. Content data unchanged
  (46 files byte-identical to 0.2.0); version bump only. Re-proven in
  game at the new pin: tag merge exact, four template censuses exact,
  unknown template id refused; control, selftest and CONTROL_FAIL
  counterfactuals fail as required.

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices (no Rust source in this slice: the packaged artefact is data, so cargo fmt/clippy/test do not apply; the package gate cargo horizon-mod check is green)

## Next slice

Re-gate gap 1 (the four replacement End features) at 7ec3f5b: the
2026-11-25 gate stopped as `blocked(no-feature-dispatch)` at `0a875da`,
and this pin newly presents `Registrar::register_feature_type` /
`FeaturesRegistrar::add_feature_type` / `FeatureType`. First prove (from
surface + api-source, before writing code) whether a registered
FeatureType can replace or cancel the vanilla spike / spawn-platform /
podium / gateway dispatch — presence of the registrar alone does not
prove replacement of the vanilla End features. If it can: add the native
half (kind decision first: this port is published as `kind = "mod"`, so a
native slice needs the maintainer-side kind route or a new id — state it
in the brief, never silently retry). In-game assertion: in a fresh
`--seed` The End world, census the centre-island platform/podium region
and assert the betterendisland spawn_platform census (290 non-air,
obsidian 121) and tower census fragments at the vanilla platform/podium
positions without any `/place template` command; differential: a stone
or vanilla-only control world keeps the vanilla platform census;
`SELFTEST=1` inverts one expected count and exits 1; an unknown feature
id is refused. If the registrar cannot reach vanilla feature dispatch,
close as `blocked(<exact symbol>)` with the audit log — and keep L1–L4
above green on the same bytes either way.
