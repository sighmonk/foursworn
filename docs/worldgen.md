# World generation inventory

The pack loads 26 worldgen and structure mods, and nothing coordinates their
spacing. This page records what is actually placed, which sets overlap, and the
density budget the pack aims for. The numbers come from the pinned jars
(`data/<namespace>/worldgen/structure_set/*.json` and the `biomes` tag of each
structure), read at the versions in `mods/`.

`spacing` is the grid size in **chunks** (one chunk is 16 blocks); `separation`
is the minimum gap between two instances. `config/sparsestructures.json5` sets
`spreadFactor: 2`, which doubles the spacing of every set that is not listed
there, so the raw values below are not what a player experiences.

## Boss arenas

| Set | Mod | Dimension | Spacing | Separation | Override | Effective |
| --- | --- | --- | --- | --- | --- | --- |
| `mowziesmobs:wrought_chambers` | Mowzie's | Overworld | 15 | 5 | 1.0 | 15 |
| `mowziesmobs:umvuthana_groves` | Mowzie's | Overworld | 25 | 8 | 1.0 | 25 |
| `mowziesmobs:frostmaw_spawns` | Mowzie's | Overworld | 40 | 16 | 1.0 | 40 |
| `mowziesmobs:monasteries` | Mowzie's | Overworld | 25 | 8 | 1.0 | 25 |
| `bosses_of_mass_destruction:lich_tower` | BOMD | Overworld | 100 | 50 | 0.75 | 75 |
| `bosses_of_mass_destruction:void_blossom` | BOMD | Overworld | 64 | 24 | 1.0 | 64 |
| `irons_spellbooks:catacombs` | Iron's Spells | Overworld | 72 | 48 | 0.75 | 54 |
| `illagerinvasion:illager_fort` | Illager Invasion | Overworld | 42 | 28 | 1.0 | 42 |
| `cataclysm:ancient_factory` | Cataclysm | Overworld | 112 | 70 | 1.0 | 112 |
| `cataclysm:cursed_pyramid` | Cataclysm | Overworld | 80 | 50 | 1.0 | 80 |
| `cataclysm:frosted_prison` | Cataclysm | Overworld | 80 | 50 | 1.0 | 80 |
| `cataclysm:acropolis` | Cataclysm | Overworld | 80 | 50 | 1.0 | 80 |
| `cataclysm:sunken_city` | Cataclysm | Overworld | 100 | 70 | 1.0 | 100 |
| `alexscaves:volcano` | Alex's Caves | Overworld | 14 | 8 | 1.0 | 14 |
| `sighmonk:wither_mausoleum` | pack datapack | Overworld | 64 | 32 | 1.0 | 64 |
| `cataclysm:burning_arena` | Cataclysm | Nether | 80 | 50 | 0.5 | 40 |
| `cataclysm:soul_black_smith` | Cataclysm | Nether | 60 | 50 | 0.5 | 30 |
| `bosses_of_mass_destruction:gauntlet_arena` | BOMD | Nether | 32 | 16 | 1.0 | 32 |
| `irons_spellbooks:citadel` | Iron's Spells | Nether | 100 | 80 | - | 200 |
| `bosses_of_mass_destruction:obsidilith_arena` | BOMD | End | 64 | 32 | 1.0 | 64 |
| `cataclysm:ruined_citadel` | Cataclysm | End | 50 | 25 | - | 100 |

`frostmaw_spawns` is raised from 25 to 40 chunks by
`config/paxi/datapacks/sighmonk-frostmaw-lair`, not by Sparse Structures.
Cataclysm sets use `cataclysm:cataclysm_random_spread`, so it is unverified
whether the Sparse Structures mixin reaches them; the override values are kept
for when it does.

## Families that are not boss content

| Family | Mods | Dimension | Sets | Spacing |
| --- | --- | --- | --- | --- |
| Dungeon | YUNG's Better Dungeons / Fortresses / Mineshafts / Monuments / Temples | Overworld, Nether | 10 | 1-50 |
| Dungeon | Iron's Spells (evoker fort, towers, dens, battleground) | Overworld, Nether | 5 | 35-85 |
| Dungeon | Cataclysm abandoned structures, Apotheosis towers, Terralith dungeons | Overworld | 4 | 9-36 |
| Dungeon | Subterrous cave dwellings, rootwood mineshafts | Overworld | 2 | 1-4 |
| Village | Terralith, Structory, Create: Structures Arise, Incendium | Overworld, Nether | 5 | 20-120 |
| Landmark | Structory, Structory Towers, Terralith, TaxTreeGiant, Alex's Caves | All three | 31 | 2-82 |
| Landmark | Born in Chaos, Create: Structures Arise | Overworld, Nether | 34 | 36-200 |
| Small decor | Born in Chaos graves, Ecologics, Twigs, Create: Structures Arise | Overworld, Nether | 31 | 20-120 |

The dense entries are cave-biome sets (Alex's Caves at 2-21 chunks, YUNG's
mineshafts at 1, Subterrous cave dwellings at 4 and its rootwood mineshafts at
1); `bettermineshafts:mineshafts` is a map-wide special case, not a grid. The
Overworld sets worth watching are `mowziesmobs:wrought_chambers` (15) and
`illagerinvasion:sorcerer_hut` (18), both already exempt from the global
multiplier or close to spawn by design.

## Cross-family biome overlaps

| Tag | Families |
| --- | --- |
| `#cataclysm:has_structure/cursed_pyramid_biomes` | `cataclysm:cursed_pyramid` (boss) and `cataclysm:desert_structures` |
| `#minecraft:has_structure/bastion_remnant` | `irons_spellbooks:citadel` and `irons_spellbooks:ancient_battleground` |

Everything else uses its own `#<namespace>:has_structure/*` tag, so there is no
broad cross-family biome contention. The clashes above are inside one mod.

## Target budget

Proposal, not fully implemented. Distance is measured from spawn (Overworld) or
from the portal (Nether).

| Family | 0-500 | 500-1500 | 1500-2500 | 2500+ |
| --- | --- | --- | --- | --- |
| Boss, Overworld | 15-25 | 40-64 | 72-112 | - |
| Boss, Nether | - | 16-40 | 40-60 | - |
| Boss, End | - | - | 50-64 | - |
| Dungeon | 10-16 | 30-48 | - | - |
| Village | - | 44-46 | 120 | - |
| Landmark | - | 26-42 | 55-82 | - |
| Small decor | - | 20-65 | 80-115 | - |

The rule behind it: a boss must be findable inside the 500-2500 block window,
dungeons may sit close to spawn, and villages, landmarks and decor move outward
so they do not crowd the eye route.

The Nether window cannot be verified from the jars: structure placement is a salt
grid anchored to the world origin, not to the portal. Use `/dumpstructuresets`
in a world and the locator in [boss-arenas.md](boss-arenas.md) to confirm.
