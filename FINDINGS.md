# FINDINGS — YUNG's Better End Island 1.21.1-NeoForge-3.1.2

Read from the pack jar and the mod's own public repository, before a single file
was copied into `content/`. Class + tier: **content / data** (ledger row 63), so
this slice is a **data carry**; the code half is a recorded gap (§5).

- Jar: `ports/_shared/licence-cache/betterendisland-1.21.1-NeoForge-3.1.2.jar`
  (Modrinth version `I52NZ1qK`, 398,130 B,
  sha256 `8005f1ea798d09fc05dad07a21ed1f393a523a718197cdbd37b1ce6d9a17e4a4`,
  sha512 `02923a1a…c95f96` — both match Modrinth's own published hashes).
- Upstream repo: <https://github.com/yungnickyoung/YUNGs-Better-End-Island>,
  read at commit `f0601ad12569ee9ca157d2222ed3bc1589d6e5fa` ("v3.1.2 version bump",
  2025-03-13) — the source of the installed 1.21.1 build. Clone deleted after
  this file was written.
- Licence: `META-INF/neoforge.mods.toml` says `license="LGPLv3"`; the jar ships
  `LICENSE_YungsBetterEndIsland`, 7,817 B, the GNU **LGPL v3** text. Rank 1
  (copyleft) — publishable under the same licence with the corresponding source.

## 1. Jar census (128 entries, 634,504 B uncompressed)

| Kind | Count | Notes |
|---|---:|---|
| `data/betterendisland/structure/*.nbt` | **41** | structure templates, 310,698 B in all |
| `data/betterendisland/tags/block/*.json` | 1 | `end_gateway_cannot_place_player_on` |
| `data/minecraft/tags/block/*.json` | 1 | an addition to vanilla's `dragon_immune` |
| `assets/betterendisland/lang/*.json` | 2 | `en_us`, `ru_ru` (config-screen strings) |
| `com/**/*.class` | 45 | features, processors, a dragon-fight rewrite, mixins |
| `*.png` | 5 | `icon.png` (256×256), `logo.png`, 2 Catalogue images, `pack.png` |
| `META-INF/` | 4 | `neoforge.mods.toml`, `MANIFEST.MF`, 2 service files |
| other | 3 | `betterendisland.mixins.json`, `pack.mcmeta`, `LICENSE_YungsBetterEndIsland` |

**There is no `data/*/worldgen/**` directory at all.** No `worldgen/structure`,
no `structure_set`, no `template_pool`, no `processor_list`, no biome tag, no
`neoforge/biome_modifier`. The mod is not a data-defined structure mod: its
structures are replaced *vanilla End features* that place these templates from
Java, with three Java structure processors.

### The 41 templates

| Family | Names | Size (x×y×z) | Non-air blocks |
|---|---|---:|---:|
| `pillar_initial_1..9` | 9 | 19×69×19 | 1,182 – 2,656 |
| `pillar_broken_1..9` | 9 | 19×69×19 | 1,262 – 2,791 |
| `pillar_guarded_1..9` | 9 | 19×69×19 | 1,341 – 2,906 |
| `pillar_bottom_1..9` | 9 | 19×67×19 | 1,081 – 2,523 |
| `tower_initial`, `tower_broken` | 2 | 29×27×29 | 3,794 / 3,732 |
| `tower_bottom_open` | 1 | 7×11×7 | 338 |
| `spawn_platform` | 1 | 7×22×7 | 290 |
| `gateway` | 1 | 3×9×3 | 36 |

Palette: 16 distinct block ids and **56 distinct block states**, every one of
which exists unchanged in the pin's 26.3 block table (`facts.json`,
35,723 states) — see `carry-manifest.json` → `state_audit`. No block id and no
property needed a rewrite (the mod is from 1.21.1, but it only uses blocks whose
names and states survived to 26.3; in particular it uses no `minecraft:chain`,
the 1.21.1 id 26.3 renamed to `minecraft:iron_chain`).

Placeholder blocks are the point of the templates: `orange_terracotta`,
`magenta_terracotta`, `purple_concrete` (pillars), `gray_concrete` (bedrock
podium), `red_concrete` (the exit portal), plus `bell`, `iron_bars`,
`cut_sandstone`, `end_stone`, the end-stone-brick family and `obsidian`.
A template placed *without* the mod's processors therefore still reads as the
placeholders — exactly what the e2e asserts.

## 2. What the mod actually does (behaviour, from the repo)

`BetterEndIslandCommon.init` registers three modules (config, command, structure
processors). The gameplay is four replacement features plus a dragon-fight state
machine:

- **`BetterSpikeFeature`** (injected at `SpikeFeature.getSpikesForLevel` and
  `placeSpike`, HEAD/cancellable): picks `pillar_initial_N` on the first fight,
  `pillar_guarded_N` 20 % of the time on a re-summon and `pillar_broken_N`
  otherwise, `N = (spikeHeight - 73) / 3` capped at 9; places the top part at
  y=60 (70 under Better End) and `pillar_bottom_N` 67 blocks below, rotates by a
  seed/position-derived rotation, and spawns the end crystal + bedrock under it
  on a re-summon (`BetterSpikeFeature.java:57-113`).
- **`BetterEndSpawnPlatformFeature`** (`EndPlatformFeature.createEndPlatform`,
  HEAD/cancellable): places `spawn_platform` 14 blocks below the platform
  position (`BetterEndSpawnPlatformFeature.java:32-40`).
- **`BetterEndPodiumFeature`** (`EndPodiumFeature`, HEAD/cancellable): the
  `tower_*` templates; `gray_concrete` becomes bedrock, `red_concrete` becomes
  the end portal when active and air when not, and the dragon egg sits on the
  podium (`BetterEndPodiumFeature.java:26-45`).
- **`BetterEndGatewayFeature`** (`EndGatewayFeature.place`, HEAD/cancellable):
  the `gateway` template instead of vanilla's bedrock gateway.
- **`EndDragonFightMixin` (504 lines) + `DragonRespawnStage`** rewrite the fight:
  extra state in `level.dat` (`PrimaryLevelDataMixin`), a respawn sequence that
  rebuilds the arena, the bell sound before a summon, and the config gates
  (`resummonedDragonDropsEgg`, `useVanillaSpawnPlatform`, `useVanillaEndGateways`,
  `spawnCentralTowerInitially`, `spawnCentralTowerOnResummon`, `playBellSound`).
  `/end_island reset [forceNewPortalPos]` (permission 2) resets the fight.
- **Processors** (`BlockReplaceProcessor`, `ObsidianProcessor`,
  `DragonEggProcessor`, registered by `StructureProcessorTypeModule`): the
  placeholder→arena conversion, the obsidian/crying-obsidian randomisation and
  the dragon egg.

## 3. Why the End differs from every Overworld structure mod here

The End's central island is **not a structure**. In vanilla 26.3 (and at the
pin) it is a feature pipeline on the `minecraft:the_end` noise generator:

- `data/minecraft/worldgen/feature/end_spike.json` ships `"spikes": []`; the
  spike list is computed at runtime from the level seed
  (`SpikeFeature.getSpikesForLevel`; the pin's
  `horizon_world::worldgen::end_spike::spikes_for_seed`), and the dragon fight
  places the crystals (`game/dragon.rs`).
- `end_platform`, `end_podium_active` / `end_podium_inactive` and
  `end_gateway_return` are **features**, not structure JSON.
- The only End structure set is `minecraft:end_cities` (outer islands, with
  `minecraft:end_city`); the central island has no `worldgen/structure`,
  no `structure_set` and no `template_pool` to add to.

So: **no structure set needs extra data**, and adding one would not reproduce
this mod — it would invent an End structure beside the arena. The templates only
appear where the code places them. That is the gap recorded in §5, and it is why
the in-game proof of this slice is a **template decode + placement** (the same
reader and state transforms worldgen uses), not a `/locate structure`.

## 4. What the data half can carry faithfully

1. the 41 templates, byte-identical, at `data/betterendisland/structure/`;
2. `data/betterendisland/tags/block/end_gateway_cannot_place_player_on.json`
   (the mod's own tag: blocks an end gateway may not drop a player onto);
3. `data/minecraft/tags/block/dragon_immune.json` — the mod's 5 additions
   (`end_stone_bricks`, its stairs/slab/wall, and `bell`), merged into vanilla's
   tag by the content fence. This is what keeps the dragon from eating the arena
   once the templates are placed;
4. `assets/betterendisland/lang/{en_us,ru_ru}.json` — the mod's own strings (they
   name the six config options; unused until a config-screen slice exists);
5. `icon.png` (256×256, 16,045 B) as the package icon.

Skipped, with reasons (recorded by `tools/carry_content.py --check`):
`logo.png` (1,200×240 marketing art — over the square-icon shape and not game
content), `catalogue_icon.png` / `catalogue_background.png` (Catalogue's launcher
page), `pack.mcmeta` (a data pack's, replaced by the `.hmod` manifest), the
`.class` files, `betterendisland.mixins.json` and `META-INF/` (code/packaging),
`LICENSE_YungsBetterEndIsland` (carried as the port's `LICENSE`, not as content).

## 5. The gap (code half, not in this package)

A faithful end-to-end port needs these, and none of them is data:

1. replacing the End's spike/platform/podium/gateway **features** at the pin's
   feature dispatch (`horizon-world/src/worldgen/feature.rs`, `feature.rs:87`
   `EndPlatform`, `feature.rs:138` `EndIsland`, and the end-spike module) with
   template placements — the SDK's `StructuresRegistrar`/`StructureType` is for
   `worldgen/structure`, which is not what these are;
2. the three **structure processors** (`BlockReplaceProcessor`, `ObsidianProcessor`,
   `DragonEggProcessor`), which is what turns the placeholders into the arena;
3. the **dragon-fight rewrite** (`EndDragonFightMixin`, `DragonRespawnStage`,
   extra `level.dat` state) and `/end_island reset`;
4. the six config options (a config dir exists at the pin, `native-mods.md`).

Until those land, the carried templates load and place but nothing in a normal
End generates them, and a placed template shows its placeholders. Both facts are
stated in `notes.md` and asserted in the e2e (the placeholder counts are the
proof that no processor ran).
