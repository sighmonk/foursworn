# Shipped configuration

Everything under `config/` is behavioural content: it reaches every player and is
treated like code. Edit it here, run `.\scripts\validate.ps1`, then
`.\scripts\sync-instance.ps1`; never edit the copies inside the Prism instance,
because the next sync overwrites them.

| Path | What it decides |
| --- | --- |
| `config/betterdays-common.toml` | day and night length |
| `config/reliable_requiem.json` | what a player keeps and loses on death, and how they respawn |
| `config/xaero/minimap/profiles/default.cfg` | what the minimap may reveal |
| `config/xaero/world-map/profiles/default.cfg` | what the world map may reveal |
| `config/jade/plugins.json` | what Jade is allowed to inspect through walls |
| `config/serilum/villagernames/customnames.txt` | villager name pool |
| `config/serilum/villagernames.json` | villager naming rules |
| `config/puffish_skills/**` | classes and skill trees, see [progression.md](progression.md) |

## Day and night

Better Days runs in `MINUTES` mode with `daySpeedMinutes = 15` and
`nightSpeedMinutes = 15`, so one full cycle is half an hour of playtime instead of
the vanilla twenty minutes. `RATIO` mode is unused; if you switch back to it, the
`*Speed` fields win and the minute values are ignored.

Weather progress, random ticks and potion timers are deliberately not scaled
(`effects.weatherEffect = "SLEEPING"`, the rest `NEVER`), so a longer day does not
speed up crops or buffs.

## Death and respawn

Reliable Requiem owns death. The gamerule route and the former KubeJS script are
gone; `config/reliable_requiem.json` is the only place these rules live:

| Setting | Value | Effect |
| --- | --- | --- |
| `keepMainInventoryChance`, `keepHotbarChance`, `keepArmorChance`, `keepOffhandChance`, `keepAccessoriesChance` | `1.0` | inventory, hotbar, armour, offhand and curios are always kept |
| `keepDurabilityLoss` | `0.0` | kept items are not damaged |
| `lostXpPercent` | `1.0` | all experience is lost on death |
| `droppedXpPerLevel`, `maxDroppedXp` | `0` | no experience orbs, so nothing can be recovered |
| `scaleRespawnHealth`, `respawnHealthPercent`, `maxRespawnHealth` | `true`, `0.5`, `20.0` | respawn at 10 HP (5 hearts) |
| `keepFood`, `minFood`, `maxFood` | `false`, `20`, `20` | respawn with a full hunger bar |
| `keepSaturation` | `false` | respawn with zero saturation |
| `enableHealthReductionOnDeath` | `false` | max health never shrinks permanently |
| `applyMementoMori` | `false` | no post-death debuff |
| `respawnRandomRadius` | `0` | respawn exactly at the bed or anchor |

Experience is the only real cost of dying. The mod ignores the `keepInventory`
gamerule and applies the percentages itself, so a player who joins with the gamerule
off still keeps their gear.

## Maps: Xaero's minimap and world map

The point is to keep navigation and waypoints while removing anything that reads
the world for you:

| Setting | Value | Why |
| --- | --- | --- |
| `display_radar` | `false` | no entity dots around the player |
| `tracked_players_on_minimap`, `tracked_players_in_world` | `false` | no player tracking or world markers |
| `minimap_cave_mode_allowed`, `minimap_auto_cave_mode` | `false`, `-1` | no automatic cave view, so no free underground scan |
| `minimap_display_redstone` | `false` | redstone is not highlighted through the map |
| `cave_mode_allowed`, `auto_cave_mode` (world map) | `false`, `-1` | same for the full map |
| `display_minimap_radar`, `display_tracked_players` | `false` | no radar or player layer on the world map |
| `map_teleport_allowed` | `false` | the map cannot run teleport commands |

Coordinates, waypoints, deathpoints, biome names and the explored-terrain map stay
enabled - those are navigation tools, not information the player has not earned.

## Jade

Jade keeps block and crop information (`harvest_tool`, `crop_progress`,
`mob_spawner`, `redstone`, `note_block`, `tnt_stability`, `enchantment_power`,
`beehive`, `villager_profession`, `potion_effects`) and loses everything that reads
inventories or stats from a distance:

| Disabled | Effect |
| --- | --- |
| `item_storage`, `fluid_storage`, `energy_storage` | no peeking into chests, tanks or batteries |
| `furnace`, `brewing_stand`, `lectern`, `chiseled_bookshelf`, `jukebox`, `item_frame`, `armor_stand` | no container contents through walls |
| `entity_armor`, `horse_stats`, `mob_breeding`, `mob_growth`, `next_entity_drop` | no hidden stats for animals and mobs |
| `player_head` | no player head icons |

`entity_health` stays on: mob health is visible, which the owner wants for the RPG
combat. Container contents and hidden stats remain hidden.

## Villager names

`config/serilum/villagernames/customnames.txt` holds 100 fantasy names; the mod
splits the file on `[,\r?\n]+`, so one name per line or a comma-separated list both
work. `villagernames.json` keeps `useCustomNames = true` and
`useBothCustomAndDefaultNames = false`, which means the vanilla name list is never
used and every villager gets a fantasy name. Adding names is a plain text edit plus
a sync; no mod rebuild is involved.
