# Shipped configuration

Everything under `config/` is behavioural content: it reaches every player and is
treated like code. Edit it here, run `.\scripts\validate.ps1`, then
`.\scripts\sync-instance.ps1`; never edit the copies inside the Prism instance,
because the next sync overwrites them.

| Path | What it decides |
| --- | --- |
| `config/betterdays-common.toml` | day and night length |
| `config/defaultoptions/options.txt` | graphics and keybinds a fresh install starts with |
| `config/reliable_requiem.json` | what a player keeps and loses on death, and how they respawn |
| `config/xaero/minimap/profiles/default.cfg` | what the minimap may reveal |
| `config/xaero/minimap/profiles/info_display_config/default.cfg.txt` | which lines the minimap HUD shows |
| `config/xaero/world-map/profiles/default.cfg` | what the world map may reveal |
| `config/jade/plugins.json` | what Jade is allowed to inspect through walls |
| `config/serilum/villagernames/customnames.txt` | villager name pool |
| `config/serilum/villagernames.json` | villager naming rules |
| `config/paxi/datapacks/sighmonk-quiet-load/` | silences the mod load chatter sent to chat |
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
| `scaleRespawnHealth`, `respawnHealthPercent`, `maxRespawnHealth` | `true`, `0.2`, `20.0` | respawn at 4 HP (2 hearts) |
| `keepFood`, `minFood`, `maxFood` | `false`, `6`, `6` | respawn with 3 drumsticks of hunger |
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
| `load_new_chunks` (world map) | `false` | the map only records chunks the client actually had loaded, so chunk preloading and Distant Horizons cannot fill in terrain nobody visited |
| `map_teleport_allowed` | `true` | the map may run its `/tp` format, which only works for players with operator rights |
| `discovered_waystone_waypoints`, `other_waystone_waypoints` | `false` | Waystones no longer add their own map waypoints, because the Waystones2Waypoints2 mod already does, and both together produced duplicates |

Coordinates, waypoints, deathpoints, biome names and the explored-terrain map stay
enabled - those are navigation tools, not information the player has not earned.
The minimap HUD shows coordinates, biome and real-world time
(`info_display_config/default.cfg.txt`); the corner it sits in is a drag position
Xaero keeps in the HUD layout, so it is set in game, not in the shipped files.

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

## Client defaults: graphics and keybinds

`config/defaultoptions/options.txt` is a full `options.txt` handed to Default
Options. It applies on a fresh install, or when a player runs
`/defaultoptions load`; an existing instance keeps its own file.

Graphics baseline: `renderDistance 12`, `simulationDistance 10`, `maxFps 144`,
`guiScale 3`, `bobView false`, fancy graphics with ambient occlusion on. Sodium,
Iris and Distant Horizons do the heavy lifting, so the vanilla values stay modest on
purpose.

Keybinds are set to keep keyboard keys unique. The mouse keeps its vanilla
LMB/RMB/MMB actions, MB4 is Ping Wheel and MB5 casts the spellbook spell. The
interesting ones:

| Action | Key |
| --- | --- |
| Open backpack | `Shift+E` |
| Open curios | `G` |
| Spyglass zoom | `` ` `` |
| Quests (Odyssey Quests) | `J` |
| Skills (Pufferfish) | `K` |
| World map / minimap settings / waypoints | `M` / `Y` / `U` |
| Waypoint at cursor / enlarge minimap | `B` / `Tab` |
| Spell wheel / cast spellbook spell | `R` / `MB5` |
| Ping location | `MB4` |
| Cataclysm ability, helmet, chest, boots | `C`, `Ctrl+C`, `Alt+C`, `Shift+C` |
| Iris shaders toggle, reload, pack screen | `F7`, `F8`, `F9` |
| Voice chat push-to-talk, mute | `O`, `N` |
| Horse call, radial, gear | `H`, `Shift+X`, `Shift+G` |

Bindings that only exist in a menu context (Create ponder on `W`, Sophisticated
transfer keys on `[` and `]`) are left at their mod defaults. The generated keyboard
map is in [keybinds.md](keybinds.md); regenerate it with
`.\scripts\generate-keybind-map.ps1` after changing a binding.

## Load chatter

Two datapack mods print to chat when a world loads: `End fight remastered loaded.`
and `[Villager Heal Golem] 1.8.x Reloaded!!!`. Paxi ships
`config/paxi/datapacks/sighmonk-quiet-load/`, which overrides
`endfight:load` with an empty function and `villager_heal_golem:load` with the same
scoreboard setup minus the `tellraw`. It is listed last in
`config/paxi/datapack_load_order.json` so the override wins.

## Mindful Darkness

`config/mindfuldarkness-client.toml` ships `dark_theme = true` (its own config
screens) with `texture_darkness = 0.5`. The per-menu dark/light switch is not
persisted by the mod, so there is no file that pre-selects dark for every container:
each screen remembers nothing across restarts and the shipped value only covers the
mod's own UI.
