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
| 1 | Four replacement End features: `BetterSpikeFeature`, `BetterEndSpawnPlatformFeature`, `BetterEndPodiumFeature`, `BetterEndGatewayFeature` (mixin HEAD/cancellable into vanilla's `SpikeFeature`/`EndPlatformFeature`/`EndPodiumFeature`/`EndGatewayFeature`) | the pin's feature dispatch (`horizon-world/src/worldgen/feature.rs`) — *not* the SDK's `StructuresRegistrar`, which registers `worldgen/structure` types | the placement, rotation, template choice and re-summon rules are Java logic. **Re-gated 2026-12-15 at 7ec3f5b: `blocked(kind-mod-cannot-carry-native)`; podium/centre-gateway additionally `blocked(no-podium-dispatch-hook)` / `blocked(no-gateway-dispatch-hook)` — see the feature-dispatch section below** |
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
updated); every other field and comment is unchanged. (Corrected 2026-12-16,
the 0.2.2 licence slice below: the claim that the content fence takes no
licence path was wrong — the sentence that followed it in the old text said
`LICENSE`, `LICENSE-GPL-3.0` and `LICENSE-NOTICE.md` stay at the port root
only, which contradicts `LICENSE-NOTICE.md:22-25,45-47`. They now ship
inside the package; see the licence-fix section at the end of this file.)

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
| Licence texts in package (`LICENSE`, `LICENSE-GPL-3.0`, `LICENSE-NOTICE.md`) | tested (0.2.2 licence slice below): absent in 0.2.1, present byte-identical at the package root in 0.2.2, `license = "LGPL-3.0-only"` declared in the packaged manifest |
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

## Feature-dispatch re-gate at 7ec3f5b (2026-12-15) — `blocked(kind-mod-cannot-carry-native)`

Gate/audit-only slice (no native code added, no manifest/kind change, no
bump). Full census: `ports/_shared/evidence/betterendisland/featuredispatch-gate.log`;
keep-green legs: `ports/_shared/evidence/betterendisland/featuredispatch/`.

**Kind ruling first.** Registry main re-verified via the GitLab API at the
gate: `kind = "mod"`, `owners = ["AdLf0208"]`. (Honest discrepancy: the API
snapshot then showed only the 0.2.0 record and MR search only !1300 merged,
while dispatch stated 0.2.1 published as !2225; either way 0.2.1 is not
duplicated and `kind = "mod"` is the verified fact.) Kind is permanent at
first publication (AGENTS.md ruling 2026-11-21): the registry refuses a
kind change (`error: xtonesreworked: its kind can't change`; silentgems
the same wall), and a content-first entry that later needs code "cannot
ship under that id". Route verdicts: content-only sufficient? **No**
(below). Native under this id? **No** (the refusal). Maintainer kind
change? Possible, maintainer-only, not executed or assumed here. New id
for the native build? Possible, orchestrator/maintainer decision. Stay
data-only? Current state.

**Census (pin 7ec3f5b).** Registration exists now — `Registrar::
register_feature_type` / `FeaturesRegistrar::add_feature_type` /
`FeatureType::place(context, origin)` (SDK `horizon-mod-vocab/src/parts/
features.rs:20-48`, `src/world/feature_type.rs:25-35`) — but it is
**native-only by construction** (`feature_type.rs:38-41`: "feature types
are native-only"; the wasm registrar panics). Engine side:
`mod_features.rs decode` refuses `minecraft:` ids ("Vanilla's namespace
is never a mod's") and `feature_graph.rs:810` falls back to registered
mod types before `BasicFeature`. `FeatureContext` has seed/random/state/
set_block but **no template API**: a native placer places block-by-block.

| Gap-1 feature | Vanilla dispatch at 7ec3f5b | Content-only? | Native FeatureType? |
|---|---|---|---|
| spike (36 pillar templates, variant by height, seed rotation) | worldgen biome step → `minecraft:end_spike`; `end_spike.rs place()` uses JSON spikes if non-empty else `spikes_for_seed(seed)`; builds vanilla pillars; dragon crystals independently use `spikes_for_seed` (`game/mobs/dragon.rs`) | **No**: fixed JSON spikes are seed-independent vanilla pillars and desync from crystals; `minecraft:template` + fixed positions cannot derive seed centres/heights/variant-by-height | Yes (registered type + placed-feature redirect) — kind wall |
| spawn platform (290) | biome step → placed `end_platform` fixed [100,49,0] → `BasicFeature::EndPlatform` 5x5 disc | Mechanics exist (content entries replace bundle entries by id; `minecraft:template` decodable) but `TemplateFeature` origin semantics differ from upstream offset placement, and platform alone is not gap1-sufficient | Yes — kind wall |
| podium (tower templates + processors) | **no placed_feature exists**; `game/world/end.rs place_podium` hand-codes the disc, never decoding `end_podium_active.json`; no podium hook in surface | **No** | **No** via registration — `blocked(no-podium-dispatch-hook)` |
| gateway (36) | outer return gateways: `end_gateway_return` worldgen feature in `end_highlands` step; centre gateway: `game/world/end.rs place_gateway` hand-codes the frame on dragon death | outer only, mechanically; centre **No** | outer yes; centre **No** — `blocked(no-gateway-dispatch-hook)` |

**Verdict: `blocked(kind-mod-cannot-carry-native)`** for the reachable
parts (spike/platform/outer-gateway require native registration), with
podium and centre-gateway additionally blocked on missing dispatch hooks
at any kind. Options recorded for the orchestrator: (O1) maintainer-side
kind change, then a native FeatureType slice; (O2) a new registry id for
the native build; (O3) stay data-only. This slice executes none of them.

**Audit close (package unchanged).** Package before and after: 0.2.1,
216,203 B, sha256 `7a95873b3e286b8c45cca8e12f3747d392b03935ee2c2cf71e8efeac95f1d34c`.
`carry_content.py --check` current (46 files); `cargo horizon-mod check`
forwarded exit 0; `fits` forwarded exit 2 (content mod, doesn't apply);
L1–L4 rerun green on the unchanged bytes (`featuredispatch/e2e-*.log`):
default PASS + EXIT:0 with every census exact as in the recut section,
control PASS + EXIT:0, selftest FAIL + EXIT:1, CONTROL_FAIL FAIL + EXIT:1.
No fresh-End generation census was run, because no content route exists
to prove — claiming one would fake the gate. `check-e2e-logs --strict`
exit 0; `check-slice --strict` exit 1 structural only (root `[native]`
manifest assumption vs this port's `content/` manifest — never fabricated).

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices, rust-review (no Rust source written: audit only, so fmt/clippy/test do not apply; cargo horizon-mod check green)

## Next slice

Orchestrator decision first (O1/O2/O3 above) — no implementation brief
can be written for this id until the kind route is chosen. If O1 (kind
change granted): native FeatureType slice registering
`betterendisland:spike` / `:platform` types (seed from `FeatureContext::seed`,
variant by computed spike height, block-by-block template placement),
redirecting `placed_feature/end_spike` + `end_platform` through the
native package's data; proof = fresh `--seed` The End world with no
`/place` — centre platform census 290 (obsidian 121) at the vanilla
fixed position and pillar templates at `spikes_for_seed` centres;
vanilla differential (no dev mod) keeps vanilla censuses; unknown
feature id refused; `SELFTEST=1` inverts one count → EXIT:1; L1–L4 stay
green. Podium/centre-gateway stay blocked until upstream adds a hook at
`place_podium`/`place_gateway` — re-check at every repin before other
work. If O3: no next code slice for this port; the data half is final at
0.2.1 and the gap rows stand as recorded.

## Licence fix 0.2.1 -> 0.2.2 (2026-12-16) — ship the LGPL texts in the package (PR #2225 item 3)

Fix slice for horizon-mods PR #2225 CHANGES_REQUESTED item 3 (missing licence
attribution). Gate log first: `ports/_shared/evidence/betterendisland/licence-fix/gate-1.log`
plus `gate-pr-comments.txt`, `gate-main-entry.toml`, `gate-author-tag-tree.txt`.

- **Review (verbatim, in gate log).** levzzz5154: "the entry declares
  `license = "LGPL-3.0-only"`, but the staged `betterendisland.hmod` archive
  (47 entries) ships no `LICENSE`, `LICENSE-GPL-3.0`, or `LICENSE-NOTICE`
  file, and `horizon-mod.toml` omits `license`." NikitaMGrimm item 3:
  "ships no licence or notice file among its 47 entries,
  `LICENSE-GPL-3.0` is absent from the `betterendisland-0.2.1` source tag
  tree, and `LICENSE-NOTICE.md:22-25,45-47` states that `LICENSE` and
  `LICENSE-GPL-3.0` ship/travel with the mod (conflicting with
  `notes.md:161-163`)."
- **Gate measurements.** `licence-gate` exit 0 (LGPL-3.0-only, dispatchable);
  `dispatch-gate` exit 0 ("OURS on main … publish an Update, never an Add").
  PR #2225 re-checked at gate time: `state: OPEN`, `mergedAt: null`,
  `headRefName: submit/betterendisland-0.2.1`, levzzz5154 CHANGES_REQUESTED.
  Registry main entry head: single version 0.2.0
  (`93c7105f…15cdcf`); 0.2.2 unused anywhere. Frozen 0.2.1 package re-measured:
  216,203 B, sha256 `7a95873b…d34c`, 47 entries, no licence entries.
  Author repo resolved from the registry `source` field:
  `AdLf0208/yungs_better_end_island`; its `betterendisland-0.2.1` tag tree
  contains `LICENSE` and `LICENSE-NOTICE.md` but **not** `LICENSE-GPL-3.0`.
  Contradiction quoted side by side in the gate log:
  `LICENSE-NOTICE.md:22-25,45-47` (texts ship/travel) vs `notes.md:161-163`
  (texts stay at the port root only). Resolved in favour of
  `LICENSE-NOTICE.md`; the 2026-11-18 notes paragraph now records the
  correction instead of the false fence claim.
- **TDD red first.** New `tools/check_licence_package.py` against the frozen
  0.2.1 package: 4 defects (three files absent, `license` omitted), EXIT:1
  (`licence-fix/red-check.log`). After the fix it is green (`green-check.log`,
  EXIT:0): 50 entries, three files byte-identical to the port root, licence
  declared. `cmp` of each zipped file against the port root also clean.
- **Packaging path (the real builder, not a hand zip).**
  `cargo horizon-mod build` in `content/` packs only manifest + `assets/` +
  `data/` (+ `icon.png`) for content mods — root `LICENSE*` files are packed
  only for code mods (`source_file`/`has_source` in the pin's
  `horizon-mod-package`), measured live (still 47 entries with the files in
  `content/`). The established campaign pattern (regions_unexplored
  `tools/notice.py`) is followed: new `tools/notice.py` appends the three
  texts post-build deterministically (fixed 1980 timestamp, order kept).
  `tools/carry_content.py` now also syncs the three files into `content/`
  on write and verifies them in `--check` (still `carry is current: 46
  files, manifest 6389728c859cb572`). Build+inject twice: byte-identical,
  232,491 B, sha256 `331373a2b0517c0b78c47f7cfe7cd5093f63db2c5ed1aa778428fe54ab38a054`,
  50 entries. `cargo horizon-mod check` EXIT:0 (`betterendisland 0.2.2 (mod,
  API 0.2, both)`, `no code: content only`); `fits` EXIT:2 (content mod,
  doesn't apply — the tool's not-applicable status, same as every prior
  slice of this port); `verify-sdk-package.py` 1/1 EXIT:0.
- **Manifest.** `content/horizon-mod.toml`: version 0.2.1 -> 0.2.2 (comment
  updated), `license = "LGPL-3.0-only"` added in the form the 26.3 content
  schema accepts (`check` green above). Data bytes unchanged (46 carried
  files byte-identical, carry-check clean).
- **In game.** Local shared-game legs on the new bytes (hosted leg below):
  default PASS + EXIT:0 with every 0.2.1 census exact (spawn_platform 290 =
  obsidian 121 …, tower_initial 3794, pillar 1182, gateway 36, unknown id
  refused); `MODE=selftest` FAIL + EXIT:1 naming the observed value
  ("minecraft:obsidian count 121, expected 999"). Logs:
  `licence-fix/e2e-local-default.log`, `e2e-local-selftest.log`. Headless:
  no screenshot leg exists in this harness; no visual claim is made.
- **Hosted.** `gh-slice.sh prepare` dry-run EXIT:1 on this layout
  (`horizon-mod.toml missing`, manifest lives under `content/`), so the
  manual content-only template adaptation (BDT run 49679149426 form) was
  used on branch `test/github-actions-betterendisland` of
  `AdLf0208/yungs_better_end_island` at commit `35e3d51`, carrying the exact
  slice bytes (content/, tools/, licence texts, delivered 0.2.2 `.hmod`).
  Route quoted: `ROUTE_BACKEND=circle … spend-Circle-first remaining 29631 >
  50% (GH core 90%)` (`licence-fix/route.log`); disposition: manual GH
  workflow, because `gh-slice prepare` refuses this content layout for
  either backend (root-manifest assumption) and the brief prescribes the
  BDT manual form. Run **49684309704** (branch head `35e3d51`):
  ladder success (licence check PASS EXIT:0 on the delivered package;
  package build+inject twice on the runner byte-identical to each other,
  `8a731536…` / 226,630 B; `check` CHECK_EXIT:0; `fits` FITS_EXIT:2
  not-applicable) and e2e success — default PASS + EXIT:0 with the same
  censuses, inverted `MODE=selftest` FAIL naming obsidian 121 vs 999 +
  EXIT:1. Logs mirrored at
  `licence-fix/hosted-run-49684309704/artifacts/` (+ `run.json`,
  `full-job-log.txt`). Honest discrepancy: the runner-built package
  (226,630 B) differs from the locally built delivered package
  (232,491 B, `331373a2…`) in compressed bytes (same 50 entries, same
  source bytes, different tool build); the workflow's `cmp` against the
  delivered file therefore did not print its success line (it runs under
  `set +e`), while the e2e leg itself launched the committed delivered
  `betterendisland.hmod` via `--dev-mod`, so the in-game proof is on the
  exact delivered bytes. No `e2e-shots` artifact was exported (headless
  harness captures no frames): text assertions only, as stated.

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices (no Rust source in this slice: content-only package, so fmt/clippy/test do not apply; cargo horizon-mod check green)

- Changelog 0.2.2: Ship the LGPL-3.0 and GPL-3.0 licence texts and
  LICENSE-NOTICE.md inside the package (50 entries) and declare
  `license = "LGPL-3.0-only"` in the packaged manifest, fixing PR #2225
  item 3. Content data unchanged (46 files byte-identical to 0.2.1);
  re-proven in game: tag merge and four template censuses exact, unknown
  template id refused, selftest inversion fails as required.
- **Orchestrator publish step (not done here, by brief):** push the source
  tag tree fix to `AdLf0208/yungs_better_end_island` — the
  `betterendisland-0.2.2` tag/release must carry `LICENSE-GPL-3.0` at its
  root (missing from the 0.2.1 tag tree) beside `LICENSE`,
  `LICENSE-NOTICE.md`, `content/LICENSE-GPL-3.0`, the updated
  `content/horizon-mod.toml` (0.2.2 + license), `tools/notice.py`,
  `tools/check_licence_package.py` and the updated `tools/carry_content.py`;
  and the registry entry on PR #2225 needs the 0.2.2 record plus the
  upstream-repository link levzzz5154 asked for (item 3's second half:
  `mods/betterendisland.toml:5-11` omits a link to the original upstream
  repository — that edit is the publish step's, not this slice's). This
  slice edits no registry files.

## Next slice

Publish 0.2.2 (orchestrator step above), then the still-open kind decision
(O1 maintainer kind change / O2 new id / O3 stay data-only) gates any
native feature-dispatch work — unchanged from the section above. In-game
assertion for that slice stays as recorded there: fresh-seed The End world,
spawn_platform census 290 (obsidian 121) at the vanilla position with no
`/place template`, vanilla differential, `MODE=selftest` inversion EXIT:1,
unknown id refused; re-check `blocked(kind-mod-cannot-carry-native)` /
`blocked(no-podium-dispatch-hook)` / `blocked(no-gateway-dispatch-hook)` at
every repin before other work.
