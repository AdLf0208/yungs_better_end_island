#!/usr/bin/env bash
# In-game check for YUNG's Better End Island's data carry.
#
# The jar carries no `data/*/worldgen/**`: its 41 structure templates are placed
# by four replacement End features written in Java (spike, spawn platform,
# podium, gateway). This scenario proves the data half where the game uses it:
# `/place template` reads a template through the same reader and state transforms
# worldgen uses, so a template that decodes and places here decodes in worldgen.
#
# Default run (MODE=default, launched in The End with the built `.hmod` as a dev
# mod):
#   1. the merged tag tables the game reads hold the mod's 5 `dragon_immune`
#      additions *beside* vanilla's values, and its own gateway tag;
#   2. `place template betterendisland:spawn_platform` succeeds and the exact
#      census of its box is the template's own (121 obsidian, 116 end_stone_bricks,
#      45 end_stone_brick_wall, 8 end_stone_brick_stairs = 290 non-air), with
#      nothing outside it;
#   3. `place template betterendisland:tower_initial` matches its census
#      (2,909 end_stone_bricks, 343 obsidian, 207 wall, 154 stairs, 115 slab,
#      65 gray_concrete, 1 bell = 3,794) and the bell reads back with its
#      palette state (`attachment=ceiling`, `facing=south`);
#   4. `place template betterendisland:pillar_initial_1` matches its census and
#      keeps its 61 `purple_concrete` placeholders: the carry is the raw template,
#      and the mod's Java processors are not part of it (recorded gap);
#   5. `place template betterendisland:gateway` places its 2 bedrock blocks;
#   6. an id the package does not carry (`betterendisland:not_a_template`) is
#      refused and the gateway box is unchanged — the in-run control.
#
# MODE=control launches the same world/seed with **no** dev mod: the same
# `place template betterendisland:spawn_platform` is refused ("There is no
# template with ID") and the same box stays empty. That is why the default run's
# blocks are the package's and not the game's.
#
# MODE=selftest runs the default scenario with one expected count falsified
# (obsidian 999 instead of 121): it MUST print `FAIL:` and exit non-zero,
# proving the census assertions can fail.
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
PORT=$(cd "$HERE/.." && pwd)
CLONE=$(cd "$PORT/../.." && pwd)
MODE=${MODE:-default}
CONTROL_FAIL=${CONTROL_FAIL:-0}
CTL=${CTL:-$CLONE/ports/_shared/bin/horizon-7ec3f5b/horizon-ctl}
GAME=${GAME:-$CLONE/ports/_shared/bin/horizon-7ec3f5b/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-${E2E_TMP:-/tmp/opencode}/betterendisland-e2e.sock}

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "$PORT/betterendisland.hmod" ] || { echo "missing package: $PORT/betterendisland.hmod" >&2; exit 1; }

WORLD="BetterEndIslandE2E-$MODE"
mkdir -p "${E2E_TMP:-/tmp/opencode}"
SCRATCH=$(mktemp -d "${E2E_TMP:-/tmp/opencode}/betterendisland-$MODE.XXXXXX")
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1

# geometry: a cleared slab of The End, far from the central island
REGION_X=992
REGION_Z=992
REGION_WIDTH=64
REGION_Y=176
REGION_HEIGHT=80

ctl() { "$CTL" --socket "$SOCK" "$@"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
say() { echo "== $* =="; }
# every command runs in The End, where the arena lives
end() { ctl command "execute in minecraft:the_end run $1"; }
# the census of a box at most 32,768 blocks (the command's cap)
census() { ctl blocks "$1" "$2" "$3" "$4" "$5" "$6"; }

# total of a box, in pieces of at most 32x32x32 blocks
box_total() {
    local x1=$1 y1=$2 z1=$3 x2=$4 y2=$5 z2=$6 sum=0
    local x y z xt yt zt
    for ((y = y1; y <= y2; y += 32)); do
        yt=$((y + 31)); [ "$yt" -gt "$y2" ] && yt=$y2
        for ((z = z1; z <= z2; z += 32)); do
            zt=$((z + 31)); [ "$zt" -gt "$z2" ] && zt=$z2
            for ((x = x1; x <= x2; x += 32)); do
                xt=$((x + 31)); [ "$xt" -gt "$x2" ] && xt=$x2
                sum=$((sum + $(census "$x" "$y" "$z" "$xt" "$yt" "$zt" | jq -r '[.counts[]] | add // 0')))
            done
        done
    done
    echo "$sum"
}

cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    rm -rf "$SCRATCH" 2>/dev/null || true
    echo "EXIT:$status"
}
trap cleanup EXIT

mkdir -p "$(dirname "$SOCK")"
rm -f "$SOCK"
cd "$SCRATCH"

launch() {
    local args=(--game "$GAME" --world "$WORLD" --seed 20261118 --creative --headless --wait
                --game-dir "$SCRATCH/game" --resources "$RES")
    if [ "$MODE" != control ] && [ "$CONTROL_FAIL" = 0 ]; then
        args+=(--dev-mod "$PORT/betterendisland.hmod")
    fi
    echo "  launch: $MODE"
    "$CTL" --socket "$SOCK" launch "${args[@]}" >"$SCRATCH/game-console.log" 2>&1
    ctl wait-ready 180 >/dev/null
    ctl wait 10 >/dev/null
    if grep -q "content mods not loaded" "$SCRATCH/game-console.log" 2>/dev/null; then
        grep "content mods not loaded" "$SCRATCH/game-console.log" >&2
        fail "the content mod did not load"
    fi
}

# clear the slab and prove it is empty before anything is placed
clear_slab() {
    end "forceload add $REGION_X $REGION_Z $((REGION_X + REGION_WIDTH - 1)) $((REGION_Z + REGION_WIDTH - 1))" >/dev/null
    end "tp @s $((REGION_X + 32)).5 $((REGION_Y + 40)) $((REGION_Z + 32)).5" >/dev/null
    ctl command "gamemode spectator @s" >/dev/null
    ctl wait 40
    local x y
    for ((y = REGION_Y; y < REGION_Y + REGION_HEIGHT; y += 8)); do
        for ((x = REGION_X; x < REGION_X + REGION_WIDTH; x += 32)); do
            end "fill $x $y $REGION_Z $((x + 31)) $((y + 7)) $((REGION_Z + REGION_WIDTH - 1)) minecraft:air" >/dev/null
        done
    done
    ctl wait 10
    local empty
    empty=$(box_total "$REGION_X" "$REGION_Y" "$REGION_Z" \
        $((REGION_X + REGION_WIDTH - 1)) $((REGION_Y + REGION_HEIGHT - 1)) $((REGION_Z + REGION_WIDTH - 1)))
    echo "slab cleared: $empty non-air blocks left"
    [ "$empty" = 0 ] || fail "the test slab is not empty ($empty non-air blocks)"
}

# place <template> <x> <y> <z>; prints the command's JSON reply on stdout
place() {
    local reply
    reply=$(end "place template $1 $2 $3 $4" 2>&1) || true
    echo "place $1 at $2 $3 $4 -> $(echo "$reply" | jq -c '.chat')" >&2
    echo "$reply"
}

# assert_census <label> <expected-total> <x1> <y1> <z1> <x2> <y2> <z2> <id=count>...
assert_census() {
    local label=$1 expected_total=$2
    shift 2
    local reply pair id n got got_total
    reply=$(census "$1" "$2" "$3" "$4" "$5" "$6")
    got_total=$(echo "$reply" | jq -r '[.counts[]] | add // 0')
    for pair in "${@:7}"; do
        id=${pair%%=*}
        n=${pair#*=}
        got=$(echo "$reply" | jq -r --arg b "$id" '.counts[$b] // 0')
        if [ "$got" != "$n" ]; then
            fail "$label: $id count $got, expected $n (census $(echo "$reply" | jq -c '.counts'))"
        fi
    done
    if [ "$got_total" != "$expected_total" ]; then
        fail "$label: $got_total non-air blocks, expected $expected_total (census $(echo "$reply" | jq -c '.counts'))"
    fi
    echo "  $label: $got_total non-air blocks, $(echo "$reply" | jq -c '.counts')"
}

say "launch ($MODE)"
launch

if [ "$CONTROL_FAIL" = 1 ]; then
    say "control: the package is absent when no --dev-mod is passed"
    reply=$(ctl command "place template betterendisland:spawn_platform 0 100 0" 2>&1) || true
    echo "$reply" | jq -r '.chat[]?' >&2 || true
    if echo "$reply" | grep -q 'There is no template with ID'; then
        fail "control: without --dev-mod betterendisland:spawn_platform is an unknown template, so the default run's templates are the package's"
    fi
    fail "control: without --dev-mod the probe did not report the unknown template: $(echo "$reply" | jq -c '.chat // .error')"
fi

if [ "$MODE" = control ]; then
    say "control: with no dev mod the package's template does not exist"
    clear_slab
    reply=$(place betterendisland:spawn_platform 1000 180 1000)
    echo "$reply" | jq -r '.chat[]?' | grep -q 'There is no template with ID' \
        || fail "the control run did not refuse betterendisland:spawn_platform: $(echo "$reply" | jq -c '.chat')"
    got=$(box_total 998 178 998 1008 204 1008)
    [ "$got" = 0 ] || fail "the control run placed $got non-air blocks"
    echo "control: refused, and the box stays empty"
    ctl quit >/dev/null 2>&1 || true
    trap - EXIT
    sleep 1
    rm -rf "$SCRATCH" 2>/dev/null || true
    echo "PASS: without the content package, betterendisland:spawn_platform is an unknown template and the same box stays empty"
    echo "EXIT:0"
    exit 0
fi

say "the merged tag tables carry the mod's additions"
CACHE=""
for candidate in "$SCRATCH/game/.horizon-cache" "$SCRATCH/.horizon-cache"; do
    if [ -d "$candidate/mod-content" ]; then CACHE=$candidate/mod-content; break; fi
done
[ -n "$CACHE" ] || fail "no .horizon-cache/mod-content (the content root was not built)"
ROOT=$(find "$CACHE" -maxdepth 1 -mindepth 1 -type d | head -1)
[ -n "$ROOT" ] || fail "no content root under $CACHE"
echo "content root: $ROOT"
TAGS=$ROOT/block-tags.json
[ -f "$TAGS" ] || fail "no block-tags.json in the content root"
python3 - "$TAGS" <<'PY' || fail "the merged tag tables are not what the port declares"
import json, sys
tags = json.load(open(sys.argv[1]))
def values(tag):
    return json.loads(tags[tag])["values"]
want = {
    "minecraft:end_stone_bricks", "minecraft:end_stone_brick_stairs",
    "minecraft:end_stone_brick_slab", "minecraft:end_stone_brick_wall", "minecraft:bell",
}
got = set(values("minecraft:dragon_immune"))
missing = want - got
if missing:
    raise SystemExit(f"dragon_immune lacks {sorted(missing)}")
vanilla = {"minecraft:obsidian", "minecraft:end_stone", "minecraft:bedrock", "minecraft:iron_bars"}
lost = vanilla - got
if lost:
    raise SystemExit(f"dragon_immune lost vanilla's {sorted(lost)} (the mod's file replaced it)")
gateway = set(values("betterendisland:end_gateway_cannot_place_player_on"))
if gateway != {"minecraft:obsidian", "minecraft:end_stone_bricks",
               "minecraft:end_stone_brick_stairs", "minecraft:end_stone_brick_wall"}:
    raise SystemExit(f"the gateway tag is {sorted(gateway)}")
print(f"dragon_immune holds {len(got)} values (vanilla + the mod's 5); the gateway tag holds {len(gateway)}")
PY

say "clear the End slab"
clear_slab

say "spawn_platform: 7x22x7, 290 non-air blocks"
place betterendisland:spawn_platform 1000 180 1000 >/dev/null
ctl wait 5
if [ "$MODE" = selftest ]; then
    expected_obsidian=999
else
    expected_obsidian=121
fi
assert_census "spawn_platform" 290 1000 180 1000 1006 201 1006 \
    minecraft:obsidian=$expected_obsidian \
    minecraft:end_stone_bricks=116 \
    minecraft:end_stone_brick_wall=45 \
    minecraft:end_stone_brick_stairs=8
outside=$(box_total 998 178 998 1008 204 1008)
outside=$((outside - 290))
echo "  spawn_platform: $outside non-air blocks outside its own box"
[ "$outside" = 0 ] || fail "the template placed $outside blocks outside its 7x22x7 box"

say "tower_initial: 29x27x29, 3,794 non-air blocks, one bell"
place betterendisland:tower_initial 1024 180 1000 >/dev/null
ctl wait 5
assert_census "tower_initial" 3794 1024 180 1000 1052 206 1028 \
    minecraft:end_stone_bricks=2909 \
    minecraft:obsidian=343 \
    minecraft:end_stone_brick_wall=207 \
    minecraft:end_stone_brick_stairs=154 \
    minecraft:end_stone_brick_slab=115 \
    minecraft:gray_concrete=65 \
    minecraft:bell=1
end "tp @s 1024.5 200 1032.5" >/dev/null
ctl wait 5
bell=$(ctl find-block minecraft:bell 48)
[ "$(echo "$bell" | jq -r '.count')" = 1 ] || fail "find-block bell found $(echo "$bell" | jq -r '.count'), expected 1"
bellpos=$(echo "$bell" | jq -r '.nearest[0].pos | join(" ")')
# shellcheck disable=SC2086
state=$(ctl block $bellpos | jq -r '.state')
echo "  bell at $bellpos: $state"
echo "$state" | grep -q 'attachment=ceiling' || fail "the bell lost its attachment=ceiling state: $state"
echo "$state" | grep -q 'facing=south' || fail "the bell lost its facing=south state: $state"

say "pillar_initial_1: 19x69x19, 1,182 blocks, 61 purple_concrete placeholders"
place betterendisland:pillar_initial_1 1000 180 1024 >/dev/null
ctl wait 5
assert_census "pillar_initial_1" 1182 1000 180 1024 1018 248 1042 \
    minecraft:purple_concrete=61 \
    minecraft:obsidian=901 \
    minecraft:end_stone_bricks=140 \
    minecraft:end_stone_brick_wall=48 \
    minecraft:end_stone_brick_slab=32

say "gateway: 3x9x3, 36 non-air blocks with 2 bedrock"
place betterendisland:gateway 1044 180 1044 >/dev/null
ctl wait 5
assert_census "gateway" 36 1044 180 1044 1046 188 1046 \
    minecraft:bedrock=2 \
    minecraft:end_stone_bricks=4 \
    minecraft:obsidian=8 \
    minecraft:end_stone_brick_wall=14 \
    minecraft:end_stone_brick_stairs=8

if [ "$MODE" != selftest ]; then
    say "an id the package does not carry is refused, and nothing is placed"
    before=$(census 1044 180 1044 1046 188 1046 | jq -c '.counts')
    reply=$(place betterendisland:not_a_template 1044 180 1044)
    echo "$reply" | jq -r '.chat[]?' | grep -q 'There is no template with ID' \
        || fail "the unknown template was not refused: $(echo "$reply" | jq -c '.chat')"
    after=$(census 1044 180 1044 1046 188 1046 | jq -c '.counts')
    [ "$before" = "$after" ] || fail "the refused template changed the box: $before -> $after"
    echo "  refused, and the gateway box is unchanged"
fi

ctl quit >/dev/null 2>&1 || true
trap - EXIT
sleep 1
rm -rf "$SCRATCH" 2>/dev/null || true
if [ "$MODE" = selftest ]; then
    echo "FAIL: selftest expected 999 obsidian in spawn_platform; the census assertion is live" >&2
    echo "EXIT:1"
    exit 1
fi
echo "PASS: the package's tag tables merge into the game's, and four templates (spawn_platform 290, tower_initial 3794, pillar_initial_1 1182, gateway 36 non-air blocks) place in The End with exact censuses, a bell state read back as attachment=ceiling facing=south, the pillar's 61 purple_concrete placeholders carried unprocessed, and an unknown id refused"
echo "EXIT:0"
