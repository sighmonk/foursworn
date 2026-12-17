# Boss arenas and structure range

The Eye Hunt uses sixteen Overworld and Nether bosses. Fifteen already have a
dedicated mod structure; the Wither is the only one that had no arena. This page
records what exists, what the pack adds, and how close the player can expect each
structure to be.

## The sixteen arenas

| # | Boss | Structure | Dimension | Placement | Notes |
| --- | --- | --- | --- | --- | --- |
| 1 | Ferrous Wroughtnaut | `mowziesmobs:wrought_chamber` | Overworld | spacing 15 | very common |
| 2 | Night Lich | `bosses_of_mass_destruction:lich_tower` | Overworld | spacing 100, factor 0.75 | cold biomes |
| 3 | The Dead King | `irons_spellbooks:catacombs` | Overworld | spacing 72, factor 0.75 | underground |
| 4 | Umvuthi | `mowziesmobs:umvuthana_grove` | Overworld | spacing 25 | jungle |
| 5 | Frostmaw | `mowziesmobs:frostmaw_spawn` | Overworld | spacing 40 | snowy plains, ice spikes, snowy beach |
| 6 | Tongbi | `mowziesmobs:monastery` | Overworld | spacing 25 | surface |
| 7 | Invoker | `illagerinvasion:illager_fort` | Overworld | spacing 42 | surface |
| 8 | Netherite Monstrosity | `cataclysm:burning_arena` | Nether | spacing 80, factor 0.5 | Nether |
| 9 | Ignis | `cataclysm:soul_black_smith` | Nether | spacing 60, factor 0.5 | Nether |
| 10 | Wither | `sighmonk:wither_mausoleum` | Overworld | spacing 64 | **added by this pack** |
| 11 | The Harbinger | `cataclysm:ancient_factory` | Overworld | spacing 112 | underground |
| 12 | Ancient Remnant | `cataclysm:cursed_pyramid` | Overworld | spacing 80 | desert |
| 13 | Luxtructosaurus | `alexscaves:volcano` | Overworld | spacing 14 | Primordial Caves |
| 14 | Maledictus | `cataclysm:frosted_prison` | Overworld | spacing 80 | snowy plains |
| 15 | Scylla | `cataclysm:acropolis` | Overworld | spacing 80 | warm ocean |
| 16 | The Leviathan | `cataclysm:sunken_city` | Overworld | spacing 100 | deep ocean |

`spacing` is the structure-set grid size in chunks, not the exact distance to
the nearest instance. A spacing of 64 means the nearest valid structure is
usually found between roughly 1000 and 4000 blocks, but the seed and the biome
can move it.

## What changed

### Sparse Structures

The pack keeps the global `spreadFactor: 2`, which makes ordinary structures
rarer, but gives the boss structure sets their own factors in
`config/sparsestructures.json5`:

- Overworld bosses: `1.0`, except Lich Tower and Catacombs at `0.75`.
- Nether bosses: Burning Arena and Soul Black Smith at `0.5`, so their first
  occurrence lands in **500-2500** blocks. The Gauntlet Arena keeps `1.0`: its raw
  spacing of 32 chunks is already inside that window, and halving it would pull the
  Nether Gauntlet to roughly 250-500 blocks.
- End bosses: `1.0`, so Obsidilith is not pushed out by the global multiplier.
- Void Blossom gets `1.0` as well: it spawns in open Overworld biomes and shares
  its spread with ordinary structures.
- Volcano gets `1.0`, so the optional Luxtructosaurus is not pushed out by the
  global multiplier.

The file is a runtime config, so a game restart is required after changing it.
`Sparse Structures` also has `/dumpstructuresets` for checking the final
placement values.

### Frostmaw

`mowziesmobs:frostmaw_spawn` is a **code structure**: its template is a 371-byte marker,
and the visible "arena" is only the `beard_thin` platform the mod raises under it. There is
nothing to rebuild in a datapack, so the pack controls placement instead, through
`config/paxi/datapacks/sighmonk-frostmaw-lair/`:

- `data/mowziesmobs/worldgen/structure/frostmaw_spawn.json` - same code type, but
  `biomes: "#sighmonk:frostmaw_lair"` instead of the mod's broad
  `#mowziesmobs:has_structure/has_mowzie_structure`.
- `data/sighmonk/tags/worldgen/biome/frostmaw_lair.json` - `ice_spikes`, `snowy_plains`,
  `snowy_beach`, `grove`, `snowy_slopes`, `snowy_taiga`. Deliberately vanilla ids: the mod's
  own tag also admits every modded snowy biome, which is why Frostmaw turned up on mountain
  horizons instead of in a findable place.
- `data/mowziesmobs/worldgen/structure_set/frostmaw_spawns.json` - spacing `25` -> `40`,
  separation `8` -> `16`, so it is a find rather than scenery.

The mob's own settings (boss bar, healing, ice-crystal theft, spawn heights) stay at the
mod's defaults; the pack ships no `mowziesmobs-common.toml` on purpose, because that file is
857 generated lines covering every Mowzie's mob and would have to be re-copied after each
update.

### Wither Mausoleum

The new structure lives in the Paxi datapack
`config/paxi/datapacks/sighmonk-boss-arenas/`:

- `data/sighmonk/worldgen/structure/wither_mausoleum.json` - jigsaw structure,
  underground step, projected 45 blocks below the surface.
- `data/sighmonk/worldgen/structure_set/wither_mausoleum.json` - 64-chunk
  spacing, 32-chunk separation.
- `data/sighmonk/worldgen/template_pool/wither_mausoleum/start_pool.json` -
  the single structure template.
- `data/sighmonk/structure/wither_mausoleum.nbt` - the generated arena.

The template is generated by `scripts/generate-wither-mausoleum.py`, which uses
only the Python standard library and writes the NBT directly. Re-run it after a
palette or layout change:

```powershell
python scripts\generate-wither-mausoleum.py
```

Layout:

- a rounded obsidian capsule, 56 x 46 x 56 blocks with a 37-block walkable
  floor diameter and a 15-block vault above the floor, lined with crying
  obsidian veins,
- a 5x5 ladder shaft from a broken blackstone platform on the surface,
- blackstone ribs, chains, soul lanterns and soul fire inside,
- a Wither statue on the north wall with **one wither skeleton skull** on the
  centre neck; the two flanking necks are snapped off,
- a three-block soul sand altar in the middle of the room.

The arena hands out no loot: there is no chest, no book and no gold in it. The
player takes the one skull from the statue, brings two more, and builds the
Wither on the altar. The room is sized so a player can circle the Wither without
touching the wall; the 56-block footprint also leaves the statue, the altar and
the ladder shaft clear of the fight.

Placement: the piece is 56 blocks wide, so it stays inside the 32-chunk
separation of the structure set, and its 46-block half-diagonal still fits the
`max_distance_from_center` of 80. The origin sits 45 blocks below the surface so
the platform lands on the heightmap, as before.

The arena does not spawn the Wither automatically and does not contain an End
Remastered eye.

## Locator

Because vanilla `random_spread` and biome restrictions cannot guarantee an exact
distance for every seed, the pack adds a locator:

- player: `/sighmonk locate`
- operator: `/function sighmonk:locate_bosses`

The command runs sixteen `locate structure` calls with operator permission and
sends the coordinates to the player. The datapack function is the fallback for
operators; its output goes to the server source. The locator is intentionally a
structure finder, not a teleport; the player still has to travel.

The pack no longer ships Explorer's Compass or Nature's Compass. The locator, the
boss structures and the craftable summon items described in
[bosses.md](bosses.md#summon-items) are the ways to reach a boss.

## Limits

- **Biome-locked structures can be farther than 5000.** Lich Tower needs a cold
  biome, Cursed Pyramid a desert, Frosted Prison snowy plains, Acropolis a warm
  ocean, Sunken City a deep ocean and Volcano a Primordial Caves biome. No
  spacing factor can create a valid biome that the seed does not have.
- **Nether distance is measured in Nether blocks.** The target is 500-2500
  blocks from the Nether spawn, not the Overworld coordinate equivalent.
- **Wither Mausoleum is Overworld-only.** The Wither can still be summoned in the
  Nether on any soul sand, as in vanilla.
- **Structure NBT is generated.** `/place structure` and an actual generated
  world are the final checks; validation only proves the JSON and NBT headers are
  well formed.

## Checks

1. `.\scripts\validate.ps1`.
2. `python scripts\generate-wither-mausoleum.py` regenerates the NBT without diff.
3. `/place structure sighmonk:wither_mausoleum` - platform, shaft, capsule, one
   skull over a snapped-off double neck, soul sand altar, no chest.
4. `/locate structure` for all sixteen entries on at least three seeds; record
   Overworld and Nether distances.
5. `/sighmonk locate` prints sixteen coordinates without an error.
6. Summon the Wither from the one statue skull plus two brought skulls; confirm
   the capsule contains the fight, that the player can circle the Wither without
   touching the walls, and that the eye still drops from the KubeJS hook.
