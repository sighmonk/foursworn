# Shipped configuration

Everything under `config/` is behavioural content: it reaches every player and is
treated like code. Edit it here, run `.\scripts\validate.ps1`, then
`.\scripts\sync-instance.ps1`; never edit the copies inside the Prism instance,
because the next sync overwrites them.

| Path | What it decides |
| --- | --- |
| `config/betterdays-common.toml` | day and night length |
| `config/defaultoptions/options.txt` | non-key graphics options a fresh install starts with |
| `config/defaultoptions/keybindings.txt` | keybinds Default Options applies on a fresh install |
| `config/fancymenu/options.txt` | FancyMenu modpack mode: menu bar and hotkeys off, welcome screen off |
| `config/fancymenu/customization/title_screen_layout.txt` | main menu background, FOURSWORN wordmark, version line and "Report a bug" button |
| `config/fancymenu/customization/pause_screen_layout.txt` | "Report a bug" button in the Esc menu, bottom-left so it never covers the vanilla buttons |
| `config/fancymenu/assets/` | pack-owned title background and `version.txt`, which the release export stamps with the release version; a missing FancyMenu leaves the vanilla menu |
| `config/cwb.json` | borderless fullscreen for Cubes Without Borders |
| `config/reliable_requiem.json` | what a player keeps and loses on death, and how they respawn |
| `config/tectonic.json` | terrain height, ocean depth and snow line |
| `config/terralith.json` | Terralith modules and its one-time chat notice |
| `config/streamsreflowing.properties` | Streams Reflowing river tuning and its one-time chat notice |
| `config/alexscaves-general.toml` | Alex's Caves world-generation warnings |
| `config/alexscaves-client.toml` | Alex's Caves visuals that clash with Distant Horizons |
| `config/DistantHorizons.toml` | Distant Horizons LOD rendering off by default, chat warnings silenced, cave culling and file logging (`ERROR` global; world-gen/renderer/network categories off) |
| `config/seedgen.json` | Distant Horizons SeedGen: off by default (`"enabled": false`) while the shipped DH renderer is disabled, so its stand-in world stops painting features into distant chunks; when enabled, structures stay off so Apotheosis does not hit its `FinalizeSpawnEvent` NPE |
| `config/ageingspawners-common.toml` | how many spawns a spawner survives |
| `config/apotheosis/**` | captured Apotheosis, Apothic Attributes and Apothic Enchanting defaults; later balance edits happen here so they are reviewable, instead of in the instance |
| `config/artifacts/**` | captured Artifacts defaults: supply rates, campsite density and the per-item loot flags |
| `config/guardvillagers-*.toml`, `config/ctov-common.toml` | captured Guard Villagers and CTOV defaults, so their AI and village toggles are reviewable; trades are still vanilla |
| `config/relics.yaml` | Relics base config: the Hunting Belt revival blacklist and the Ring of the Seven Deadly Sins attribute blacklist; extended per-relic configs stay off until generated in a world |
| `config/chunksmith/config.json` | whether joining a world starts Chunksmith's chunk pregeneration, and whether explored chunks feed its LOD store |
| `config/irons_spellbooks-server.toml` | Iron's Spells server rules, including whether a player can hit their own summons |
| `config/irons_spellbooks_spell_config/irons_spellbooks/spectral_hammer.json` | Spectral Hammer balance: a 120 s cooldown at every level and a 6.0 mana multiplier, so the large prism costs 90-210 mana instead of 15-35 and cannot be spammed |
| `config/xaero/minimap/profiles/default.cfg` | what the minimap may reveal |
| `config/xaero/minimap/profiles/info_display_config/default.cfg.txt` | which lines the minimap HUD shows |
| `config/xaero/world-map/profiles/default.cfg` | what the world map may reveal, and its zoom limits |
| `config/xaerohud.txt` | Xaero HUD layout: the minimap is pinned to the top-right corner |
| `config/obscuria/loot_journal-client.toml` | pickup notifier anchored bottom-right so it sits beside the hotbar and clears the subtitle box |
| `config/stylisheffects-client.toml` | moves the status-effect icons from the top-right minimap corner to the top-left, keeping the vanilla 24 px size |
| `config/jade/plugins.json` | what Jade is allowed to inspect through walls |
| `config/jade/hide-entities.json` | entity types Jade never shows a tooltip for |
| `config/serilum/villagernames/customnames.txt` | villager name pool |
| `config/serilum/villagernames.json` | villager naming rules |
| `config/paxi/datapacks/sighmonk-quiet-load/` | silences the mod load chatter sent to chat; the `endfight:load` override keeps the full EDF 5.0.2 setup minus the `tellraw` lines |
| `config/paxi/datapacks/sighmonk-tick-guards/` | skips the EDF Remastered and Darceno's Minecarts tick bodies while no dragon, miniboss or minecart exists, see [Idle datapack ticks](#idle-datapack-ticks), and overrides Horde Nights 1.3.15's two malformed zombie functions |
| `config/paxi/datapacks/sighmonk-dragon-minions/` | replaces EDF Remastered's four vanilla End Zombies with Endermaptera, an End Islands Enderman, an Iron's Spells necromancer and a Born in Chaos bone imp |
| `config/paxi/datapacks/sighmonk-boss-arenas/` | Wither Mausoleum structure and the boss locator, see [boss-arenas.md](boss-arenas.md) |
| `config/paxi/datapacks/sighmonk-quest-data/` | structure tags the quests match against, see [quests.md](quests.md) |
| `config/paxi/datapacks/sighmonk-structure-placement/` | keeps third-party structures on solid ground instead of the water surface, takes the monster room out of the oceans, disables the miniskyvillage, the tower of ochrum and the two `create_structures_arise` pillager structures that caused jigsaw anchor faults, and cleans stale `minecraft:air` item stacks from 64 third-party structure templates (`create_structures_arise`, `ctov`, `chefsdelight`, `betterjungletemples`, `irons_spellbooks`) |
| `config/paxi/datapacks/sighmonk-jbt-items/` | retargets Jake's Build Tools recipes, advancement icons, give functions and scoreboard objectives from the vanilla carrier stacks to the real `mr_jakes_buildtools:*` items registered in KubeJS, see [Jake's Build Tools items](#jakes-build-tools-items) |
| `heracles_options.json` | quest book client settings; ships `showTutorial: false` and the pinned list at the left quarter (`pinnedIndex: 1`) |
| `config/sparsestructures.json5` | structure rarity, including the boss-specific spread factors, see [worldgen.md](worldgen.md) |
| `config/paxi/resourcepacks/sighmonk-resources/` | pack-owned visuals: skill tree tiles, overlapping-name fixes, the Stay True leaf model overrides and the random-variant base texture overrides, see [Pack-owned visuals](#pack-owned-visuals) |
| `config/paxi/resourcepacks/*.zip` | bundled third-party texture and GUI packs, see [modpack.md](modpack.md#resource-packs) |
| `config/regions_unexplored/common.json` | which Regions Unexplored biomes may generate; disables the three that share a name with a Terralith biome |
| `config/puffish_skills/**` | classes, subclasses and the Draconic Legacy point tree; subclasses have a 29-point limit for 29 nodes, so they can be filled completely, see [progression.md](progression.md) |
| `config/sighmonk_tokens.json` | which trees each token menu lists (`always_listed`, `hidden`, `dragon_token_listed`) and which tags unlock the rest, see [progression.md](progression.md) |
| `config/sighmonk.json` | pack-owned KubeJS switches; today only `respec.enabled`, which gates the Echo of Rebirth respec item (off) |
| `config/heracles/**` | quest chapters, ids, tasks and rewards, see [quests.md](quests.md) |
| `config/eyeconfig.json` | strips every default End Remastered eye source so only bosses drop eyes |
| `config/EndRemastered-NeoForge/endrem.json` | disables the Cryptic/Evil eye default sources, vanilla eye insertion and eye break on throw |
| `wip/` | staged work in progress, excluded from `index.toml` and the `.mrpack`; currently the four apocalypse bosses and the reborn dragon, see [playtest.md](playtest.md) |
| `wip/config/fiw_bosses/bosses/sighmonk_ender_dragon_reborn.json` | the custom final dragon: stats, phase multipliers, loot and quest hook (not shipped in the playtest build) |
| `wip/config/fiw_bosses/bosses/sighmonk_apocalypse_*.json` | the four apocalypse bosses: sigil and summon items, phases, guaranteed core loot and quest dummies (not shipped in the playtest build) |
| `config/boss_checklist/**` | the checklist UI defaults; its custom Fiw Bosses entry is staged in `wip/`, see [Boss Checklist](#boss-checklist) |
| `kubejs/server_scripts/sighmonk_bosses.js` | removes the crafted eyes, drops the 16 boss eyes, fires the shared-credit boss and first-dragon quest dummies, sets the first-dragon flag and leaves the Dragon Crystal ritual, portal and tier handling to the `sighmonk-bosses` mod |
| `config/fiw_bosses/bosses/playtest_reborn_shim.json` | the Fiw shim the playtest ritual spawns before KubeJS swaps in a real, buffed Ender Dragon |
| `kubejs/server_scripts/sighmonk_playtest.js` | playtest endgame: trophy crystal recipes, the shim swap, dragon tier scaling, shared trophy credit and the end-crystal respawn block |
| `wip/kubejs/server_scripts/sighmonk_apocalypse.js` | the eye -> sigil, core -> crystal and apocalypse summon recipes plus the `#sighmonk:end_eyes` tag (not shipped in the playtest build) |
| `wip/kubejs/startup_scripts/sighmonk_apocalypse_items.js` | registers the four sigils, four cores and four apocalypse summon items (not shipped in the playtest build) |
| `kubejs/server_scripts/sighmonk_arenas.js` | the `/sighmonk locate` boss structure locator and the operator-only `/sighmonk playtest tokens`, `eyes` and `reset-dragon` helpers |
| `kubejs/startup_scripts/sighmonk_items.js` | registers the Echo of Rebirth respec item |
| `kubejs/startup_scripts/sighmonk_jbt.js` | registers the 15 Jake's Build Tools items under `mr_jakes_buildtools` with their `custom_data`, `custom_model_data`, durability, rope-ladder `BlockItem`, void-bundle `BundleItem` and generated item models |
| `kubejs/assets/mr_jakes_buildtools/lang/en_us.json` | English names for the 15 Jake's Build Tools items |
| `kubejs/assets/mr_jakes_buildtools/models/item/` | item models for the custom `rope_ladder` and `void_bundle` items |
| `kubejs/server_scripts/sighmonk_jbt.js` | right-click equips the Jake's Build Tools hardhat into an empty head slot |
| `kubejs/startup_scripts/sighmonk_summon_items.js` | registers the 15 Eye Hunt summon items (`sighmonk:summon_*`; the Wither stays on the skull altar) |
| `kubejs/server_scripts/sighmonk_summon.js` | right-click summoning for those items, refusing a second copy of the same boss within 128 blocks |
| `kubejs/server_scripts/sighmonk_summon_recipes.js` | the demanding 3x3 recipes for the 15 Eye Hunt summon items |
| `kubejs/server_scripts/sighmonk_recipes.js` | the Echo of Rebirth recipe, registered only when `config/sighmonk.json` enables it |
| `kubejs/server_scripts/sighmonk_respec.js` | bottom-up skill reset for the respec item, including the dragon gate tree, behind the same switch |
| `kubejs/server_scripts/sighmonk_backpack_weight.js` | slows players who carry more than one Sophisticated Backpack, see [Backpack weight](#backpack-weight) |
| `mods/sighmonk-advancements.pw.toml` | advancement announcements and the advancement counter the hunter quests read |
| `kubejs/server_scripts/sighmonk_migration.js` | one-time progression migration for older saves |
| `kubejs/server_scripts/sighmonk_notice.js` | one-time first-join chat notice pointing at the optional shader and Distant Horizons toggles |
| `kubejs/server_scripts/sighmonk_unification.js` | cross-mod duplicate cleanup: hides redundant duplicate blocks and items from EMI, removes their duplicate recipes, adds Alex's Caves limestone to the Create stone palette |
| `kubejs/data/create/recipe/crushing/mithril_ore.json` | lets crushing wheels process mithril ore at the usual Create rate, so a factory is an alternative to hand mining instead of a gate |
| `kubejs/data/create_ironworks/recipe/**` and `kubejs/data/create/recipe/**` | re-ships the Create: Ironworks 4.0.3 processing recipes with the 1.21 result encoding, so the brass, bronze, steel and tin chains load, see [performance.md](performance.md#the-create-121-result-encoding) |
| `kubejs/client_scripts/sighmonk_tooltips.js` | summon item and respec item tooltips, relic name colour, the Astral Satchel name, Incendium biome names; summon tooltips skip ids not registered in the active pack state (`Item.exists`), because the four apocalypse summons are staged in `wip/` |

## Quests and the KubeJS bridge

`config/heracles/` is the quest data: `groups.txt` lists the chapter tabs,
`group_settings.json` stores their icons, and `quests/<group>/<id>.json` holds one
quest each. The id is the file name, so it cannot contain `/`; see
[quests.md](quests.md) for the id format and the reward rules.

`kubejs/server_scripts/sighmonk_awakening.js` is behavioural content outside
`config/`: it listens to Iron's Spellbooks casts (`ISSEvents.spellOnCast` from
`irons_spells_js`) and marks the Awakening spell and summon quests. It ships at the
pack root and reaches players through the same sync. If `irons_spells_js` is ever
removed, the script must go with it, otherwise those two quests become impossible.

`kubejs/server_scripts/sighmonk_quest_hud.js` keeps the Heracles pinned-quest HUD
on the active quest. It reads the quest progress through the mod's own
`QuestProgressHandler`/`PinnedQuestHandler` classes, picks the first available
incomplete quest in chapter order, and syncs that pin to the player. A manual pin
is left alone; if the mod ever moves those classes, the script logs a warning and
the HUD simply stops auto-updating.

`kubejs/server_scripts/sighmonk_quests.js` is the second quest bridge. It counts
blaze rods and `create:andesite_alloy` pickups per player, reads the Summoner
shared nodes and one complete branch through `SkillsAPI`, and fires the
`sighmonk_blaze_rods`, `sighmonk_factory_output`,
`sighmonk_summoner_complete` and `sighmonk_first_pickup` dummies. The counters live
in `player.persistentData`, so they survive a relog. The script has no client
dependency and is safe on a dedicated server.

`sighmonk-advancements` (`AdvancementCounter`) is the third bridge, and the only one
that lives in a mod rather than a script. It counts displayed advancements, ignores
recipe advancements, seeds the counter from the player's existing advancements on first
join, and publishes the total to the `sighmonk_advancements:advancements` custom stat
registered by `ModStats`. The counter in `player.persistentData` and the custom stat are
both per player, and `adv_cycle` sets `individual_progress: true`, so Heracles never
shares the repeatable cycle between players. The `Advancements` chapter reads that stat
through `heracles:stat`, which is why every hunter card shows real `current / target`
progress instead of flipping from `0/1`.

`kubejs/server_scripts/sighmonk_migration.js` performs a one-time progression
migration per player: it erases the class and subclass pools bottom-up, resets
`dragon` and `base`, then clears the legacy point sources and unlock tags. Older saves
were created while class trees carried starting points and the dragon tree owned every
subclass gate; erasing first refunds spent points and stops old point sources from
funding a tree before it is chosen. The `sighmonk_progression_v3` flag marks the
migration.

`kubejs/startup_scripts/sighmonk_items.js` registers `sighmonk:skill_reset` (Echo of
Rebirth), `sighmonk/server_scripts/sighmonk_recipes.js` adds its expensive recipe,
and `sighmonk/server_scripts/sighmonk_respec.js` resets the trees bottom-up.
`sighmonk/client_scripts/sighmonk_tooltips.js` adds the usage tooltip. The item is
consumed on use and does not touch quest point sources, so earned points stay
earned.

## Echo of Rebirth switch

`config/sighmonk.json` is the pack's own KubeJS switchboard. It ships with the
respec item **off**:

```json
{
  "respec": {
    "enabled": false
  }
}
```

Both server scripts read it at load time with `JsonIO.read('config/sighmonk.json')`
(the KubeJS 2101 `JsonIO` global, which resolves relative paths against the game
directory), so a `/reload` or a restart picks up an edit.

| Value | What the pack does |
| --- | --- |
| `false` (shipped) | `sighmonk_recipes.js` registers no recipe, so no recipe viewer shows a way to craft the Echo, and `sighmonk_respec.js` answers any right-click on an existing copy with "disabled in this pack", resetting nothing and consuming nothing |
| `true` | the recipe is registered and sneak + right-click runs the full reset: every tree bottom-up, the unlock tags cleared, the item consumed, the sound played |

The item itself stays registered either way, because `sighmonk:skill_reset` is a
stable id that quests and Fiw Bosses reference. Turning the switch off therefore
removes the way to obtain it, not the item. A missing or unparsable file falls back
to off. The player-facing semantics are in [progression.md](progression.md).

The pack-registered items carry a real rarity set on the KubeJS `ItemBuilder`:
`.rarity('rare')` on the four sigils and the Echo of Rebirth, `.rarity('epic')`
on the four cores. The 2101 KubeJS build takes a `Rarity` enum there, so the
name colour is the item's actual rarity in the tooltip and in EMI. A styled
`displayName` was rejected because it changes only the pixels and leaves the
item common for tooltips and recipe viewers. No item id, texture or model
changed.

The `sighmonk-quest-data` datapack also carries the signals Heracles cannot read:
`#sighmonk:incendium` for the Incendium structures, `sighmonk:finish_gateway` for
the Gateways trigger, and `sighmonk:mythic_affix` for the Apotheosis mythic rarity.
They are plain JSON under `data/sighmonk/`; a broken advancement shows up in the
server log at load time.

## Day and night

Better Days runs in `MINUTES` mode with `daySpeedMinutes = 15` and
`nightSpeedMinutes = 15`, so one full cycle is half an hour of playtime instead of
the vanilla twenty minutes. `RATIO` mode is unused; if you switch back to it, the
`*Speed` fields win and the minute values are ignored.

Sleeping accelerates time only once at least half of the Overworld's active
(non-spectator) players are in bed (`ratioPlayersForSleep = 0.5`); below that
threshold the night runs at its normal speed. Once the threshold is met, time speed
climbs from `sleepSpeedMin = 1.0` to `sleepSpeedMax = 30.0` along the
`sleepSpeedCurve = 0.3` sigmoid, so 50% sleeping takes about 85 seconds to reach
morning, 75% about 48 seconds and 90% about 34 seconds. When every active player is
sleeping (`sleepSpeedAll = 110.0`, including single-player) the night finishes in
about 8 seconds, close to vanilla. Players in other dimensions do not count toward
the Overworld ratio.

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

## Terrain height

Tectonic's `vertical_scale` is the one knob that decides how far terrain rises above
sea level: doubling it doubles the surface height at a given point. The pack ships
`0.75` instead of Tectonic's `1.125`, which is 67% of the default relief and makes
hills and mountains roughly 33% shorter. The values that depend on height follow it
down:

| Setting | Shipped | Was | Why |
| --- | --- | --- | --- |
| `global_terrain.vertical_scale` | `0.75` | `1.125` | flatter world, same horizontal scale |
| `general.snow_start_offset` | `64` | `128` | snow line drops with the terrain |
| `oceans.ocean_depth` | `-0.15` | `-0.22` | oceans stay proportional to the lower land |
| `oceans.deep_ocean_depth` | `-0.3` | `-0.45` | same for deep oceans |
| `oceans.monument_offset` | `-20` | `-30` | ocean monuments sit on the shallower floor |

The four height-dependent values are still tuned for `0.7`: `0.75` is 7% more relief
than they were chosen for, which keeps the snow line and the ocean floors in the same
proportion to the land, so they stay as they are.

`min_y`/`max_y` (`-64`/`320`), `elevation_boost` and `ore_fix` stay at their
defaults, because the world height is not lowered, only compressed.

The file is written as plain JSON, without the `//` comments Tectonic generates:
`validate.ps1` parses every `*.json` in the repository, and those comments break
strict JSON parsing.

Terrain height is world generation, not a runtime toggle: chunks generated before a
change keep their old height. Raising `vertical_scale` from `0.7` to `0.75`
therefore only shapes newly generated chunks, and an existing world gets a visible
cliff at the border of the new ones. The pack assumes a new world.

## Terralith modules

`config/terralith.json` is the only module switch in the pack that can produce
floating terrain. `modules.skylands` ships `false`: the flying islands carried
third-party structures out of reach, dropped mobs off their edges and hid the
horizon the eye hunt reads.

| Module | Shipped | Why |
| --- | --- | --- |
| `skylands` | `false` | no floating islands, so nothing spawns on or falls off sky terrain |
| `terrain_slabs` | `true` | shapes cliffs and coastlines in place; it never detaches terrain |
| `custom_structures` | `true` | Terralith's own structures, all built on the surface |
| `intro_message` | `false` | its one-time chat notice, see [Load chatter](#load-chatter) |
| `recipe_changes`, `vanilla_stone_gen` | `false` | they change items and stone, not world shape |

Nothing in the pack assumed the skylands existed: no quest, structure list or
document names them, so disabling the module changed no other content. Biomes,
caves and ocean depth are untouched. Like every terrain feature, skylands belong
to the chunk that generated them, so worlds created before the switch keep their
islands and a new world is the only way to see the change.

## Structures that used to float on water

Born in Chaos' three dark towers (`born_in_chaos_v1:dark_tower_plain`,
`dark_tower_forest`, `dark_tower_taiga`) and Create: Structures Arise's
`create_structures_arise:createpickaxestatue` projected their start piece onto
`WORLD_SURFACE`/`WORLD_SURFACE_WG`. With Tectonic's low coastline (see above) a lot
of `plains`/`forest` terrain ends up below sea level while the chunk keeps its land
biome, so the heightmap reported the *water* surface and the building appeared to
stand on open sea.

The pack ships `config/paxi/datapacks/sighmonk-structure-placement/`, listed in
`config/paxi/datapack_load_order.json`. It holds a full copy of each of the four
structure files, identical to the mod's except for
`"project_start_to_heightmap": "OCEAN_FLOOR_WG"`. `OCEAN_FLOOR_WG` is the topmost
solid block and ignores water, so the start piece lands on the seabed where the
chunk is flooded and on the ordinary surface where it is not. `start_pool`, `size`,
`step`, `spawn_overrides` and `terrain_adaptation: beard_thin` are copied unchanged,
so the mod's own template pools and the terrain blending still load.

A stricter `biomes` tag was not an option: the chunk is still `plains` or `forest`
when Tectonic drowns it, so no biome predicate separates a dry coast from a flooded
one. The override fixes floating, not the coastline - a structure in standing water
now sits on the seabed with `beard_thin` blending terrain around it, which reads as
an island or a half-submerged ruin rather than a building on the beach. Structures
that already stood on dry land keep their height.

Verify a new world with `/locate structure
born_in_chaos_v1:dark_tower_plain` (and the other three ids): the coordinates must
not land on open water with nothing underneath. `/execute if biome` at the site
confirms the biome is the expected land one. Chunks generated before the change
keep the old placement.

### The second batch of drowned structures

Four more surface structures had the same defect and now ship the same
`OCEAN_FLOOR_WG` override in `sighmonk-structure-placement`:
`born_in_chaos_v1:farm` (`WORLD_SURFACE`, `meadow`/`plains`/`savanna`),
`create_structures_arise:createlosttrainstation` and
`alshanex_familiars:hunter_campsite` (`WORLD_SURFACE_WG`, the latter in
`#minecraft:is_forest`), and `illagerinvasion:sorcerer_hut` (`WORLD_SURFACE_WG`,
`dark_forest`). The familiar campsite looks like a config problem but is not: the
mod has no placement setting, only the worldgen file, and its biome tag is a plain
forest tag, so a Tectonic-drowned forest chunk sends it to the water line like the
rest.

`create_structures_arise:createmonsterroom` fails differently and is not a
heightmap case at all: it has no `project_start_to_heightmap`, places at an absolute
`uniform(-40, 70)` height on the `surface_structures` step, and its `biomes` was
`#minecraft:is_overworld`, so it could generate inside the water column of an ocean
or deep ocean. Its override keeps every field and narrows `biomes` to the mod's own
`#structures_arise:landbiomes`. What is left after that is the same residual as the
#228 batch: in a land chunk that Tectonic drowned, the absolute height band can
still put the room above the local sea floor. Making that impossible needs a
heightmap-relative start height, which a jigsaw structure cannot express for an
underground room; the pack accepts the residual instead of lowering the band and
losing every placement between y 56 and 70.

`bettermineshafts:mineshaft_lush` is not fixed by placement and gets no override.
Its structure file carries no `start_height` and no `project_start_to_heightmap`;
the custom `bettermineshafts:mineshaft` type takes its depth from YUNG's own
`minY`/`maxY` config and digs a `VerticalEntrance` up to `SurfaceHelper`'s surface
height. Its biome tag is `minecraft:lush_caves` only, and lush caves also generate
below the ocean floor, so the entrance breaches the seabed and the mine reads as a
hole in the sea. No datapack field can restrict a biome to its dry occurrences, and
shortening the entrance needs the Java mod. The honest options are excluding the
lush variant by overriding `#bettermineshafts:has_structure/better_mineshaft_lush`
(which also removes it from every dry cave) or reporting it to YUNG's; the pack
keeps the variant and documents the flaw.

### Four Create: Structures Arise structures removed from worldgen

`create_structures_arise:createminiskyvillage` and
`create_structures_arise:towerofochrum` ship as overrides in the same datapack, with
`"start_pool": "minecraft:empty"` and every other field copied from the mod. The
miniskyvillage contains a beacon, which the pack does not hand out from worldgen, and
the tower of ochrum goes with it.

`create_structures_arise:pillagersteampunkairship` and
`create_structures_arise:pillager_boat` are disabled the same way after Chunksmith
attributed seven `block-attached entity: anchor more than 16 blocks from the entity`
faults to them on 2026-12-14. The boat also had a `block_ignore` template-pool
override for carving air through the sea; that file stays but is no longer reached
while the structure is disabled. Report the faults upstream before re-enabling either
structure.

`minecraft:empty` is vanilla's pool without elements (`elements: []`), the one every
`fallback` points at; `JigsawPlacement` returns no start for it, so the structure is
still registered and `/locate structure` finds nothing, while no pieces and no
`beard_thin` platform are placed. Only the `start_pool` line differs from the mod, so
the ids stay valid for the mod's advancements and for `/place structure`.

A structure-set override was the other option and was rejected: the two structures
each own a dedicated set with weight 1, so an empty `structures` list would work, but
it is a less documented state than the empty start pool and the file would have to
track the mod's `spacing`, `separation` and `salt` to stay a copy. Nothing else
shares either set, so the rest of Create: Structures Arise still generates.

### The pillager boat's trench of air

`create_structures_arise:pillager_boat` is a jigsaw on `surface_structures` with
`terrain_adaptation: none`, `start_height` absolute 0 and
`project_start_to_heightmap: WORLD_SURFACE_WG` in `#structures_arise:oceans`. The
terrain adaptation is already `none`, so the beard is not what cuts the water.

The cause is in the template. `create_structures_arise:pillager_boat` is
28 x 65 x 76 and stores 6669 `minecraft:air` blocks, exactly 103 in every layer from
y 0 to y 64: the whole `z = 0` row of the bounding box (with one gap) plus the whole
`x = 0` column, a one-block-thick L on two outer faces that runs the full height of
the structure. Placed in an ocean those air blocks overwrite the water, which is the
trench that follows the boat.

The fix overrides the structure's template pool
(`data/create_structures_arise/worldgen/template_pool/pillager_boat.json`), keeps
the single element and adds `{"Name": "minecraft:air"}` to the existing
`minecraft:block_ignore` processor that already skipped `minecraft:structure_block`.
An ignored block is never placed, so the water stays water, and above the waterline
nothing changes because the world block there is already air. The hull, the fences
and the machinery are untouched. The structure file itself needs no override.

The caveat is the usual one for overriding another mod's template: if a future
version of Create: Structures Arise starts using air below the waterline to carve a
dry interior, that interior would stay flooded. The shipped NBT has air only on the
two outer faces, so nothing is lost today.

### Structure templates with stale air item stacks

Templates saved before 1.20.5 stored empty item slots as
`{id:"minecraft:air",Count:...}` item compounds. `ItemStack.parseOptional` rejects
that stack, so every chunk load of such a template logs
`Tried to load invalid item: 'Item must not be minecraft:air'` at error level. The
2026-12-26 Nether session logged 197 of them from C2ME worker threads, 183 in a
single burst once `create_structures_arise:darkcastle` (`darkest_castle111.nbt`,
165 air stacks), `deadlordshouse` (`dead_lords_house1.nbt`, 14) and
`obsidiantemple` (`obsidian_temple.nbt`, 4) generated; the remaining 14 came from
the same templates at 00:54:48. Scanning all installed jars for the compound found
114 templates; the datapack overrides 64 of them under `data/<namespace>/structure/`:

| Source | Templates | Air stacks |
| --- | --- | --- |
| Create: Structures Arise | 16 (3 Nether, 13 Overworld) | 422 (183 + 239) |
| CTOV | 42 (the 21 `factory` and 21 `restaurant` village jobsites) | 278 |
| Chef's Delight | 4 | 4 |
| YUNG's Better Jungle Temples | 1 (`create_floor_2_sawblade_room`) | 8 |
| Iron's Spellbooks | 1 (`catacombs/hallway/hallway_stairway`) | 1 |

Only the air item values (`Item`, `HeldItem`, `Filter`, `FrequencyFirst`,
`FrequencyLast`, `heldItem`, `Container` and the `Inventory/Compartments` list)
were replaced by empty compounds `{}`; blocks, positions and all other NBT are
unchanged. `create_bastion` carries no air items and stays untouched. Placing the
64 overridden templates with `/place template` on the headless server logs no
invalid item errors, and a fresh world started with seed 4242 generated its spawn
area without one; the same templates straight from the jars log them (40 from the
eight sampled for #534).

Two groups are left alone:

- Villager trades store `Offers/Recipes/<n>/buyB` = `{id:"minecraft:air",...}` in
  eight templates: Structory (5: `outcast_villager/settlement_large`,
  `entities/villager/bandit`, `entities/villager/outlander`,
  `entities/villager/vagabond`, `unsorted/villager_outpost`), Terralith
  (`unsorted/villager_outpost`), Born in Chaos (`mini_ferma`) and Iron's Spellbooks
  (`evoker_fort/villager_spawns/villager_mage`). `MerchantOffer.CODEC` reads `buyB`
  as a lenient optional field, so the air entry is dropped silently and the trade
  stays a single-item trade - no log line, no broken offer. A placed Structory
  `bandit` keeps its offers and logs nothing. The 13 patched Overworld Create:
  Structures Arise templates carry one such `buyB` in
  `create_mini_sky_village_new`, left as it is for the same reason.
- 42 CTOV jobsite templates reference blocks of mods the pack does not ship:
  `scguns:gun_bench` in the 21 `gunsmith` templates and
  `pneumaticcraft:display_table` / `display_shelf` in the 21 `mechanic` templates.
  An unknown palette block reads as `minecraft:air` (`NbtUtils.readBlockState`), so
  no block entity is created and the item NBT is never read. Revisit them if those
  mods ever join the pack.

One override also drops a hanging entity. `dead_lords_house1` carried an invisible
item frame holding a `create:wrench`, with `TileX: -307, TileY: 1, TileZ: -402` from
the world the template was saved in. Vanilla `StructureTemplate` rewrites only `Pos`
when it spawns template entities and leaves `TileX/TileY/TileZ` alone, so
`BlockAttachedEntity.readAdditionalSaveData` finds the anchor more than 16 blocks
away and logs `Block-attached entity at invalid position`; Chunksmith files that as a
worldgen fault for `create_structures_arise:deadlordshouse`. The frame still spawned
at the right place, so dropping it only takes the log line and the fault away (#569).
Five other overrides keep hanging entities with stale anchors - 60 item frames in
`create_dungeon_base_update1`, 13 in `darkest_castle111`, 2 in `pillager_boat`, 4 in
`pillager_massive_warship1` and 3 in `catacombs/hallway/hallway_stairway` - and stay
as they are because those frames are visible decoration.

The overrides are full copies of the templates, so a mod update that changes one of
these structures is masked until the file is refreshed from the new jar.

## Alex's Caves and Distant Horizons

Alex's Caves tints ambient light per biome (`biome_ambient_light_coloring`), and
Distant Horizons cannot build matching LODs while that is on. The DH mod-support
wiki and the Alex's Caves issue for it both point at the same fix, so
`config/alexscaves-client.toml` ships `biome_ambient_light_coloring = false`.

DH's compatibility check only sees that `alexscaves` is loaded; it cannot tell that
the config fix is already applied, so it still prints "partially incompatible mod
detected: Alex's Caves". The shipped
`common.logging.warning.showModCompatibilityWarningsOnStartup = false` drops that
false positive.

The cave-biome fronts are still underground, and DH's cave culling keeps LODs out of
0-light areas. `config/DistantHorizons.toml` lowers `caveCullingHeight` from `60` to
`30` to match the shorter terrain; turn `enableCaveCulling` off if you want the cave
biomes themselves visible in the distance at the cost of GPU time.

## Spawners

Ageing Spawners caps how long a spawner lasts. The pack runs it in `BLACKLIST` mode
with an empty blacklist, so every mob counts and every spawner ages:

| Setting | Value | Why |
| --- | --- | --- |
| `spawnerMode` | `BLACKLIST` | with no blacklist entries every spawner ages |
| `playerPlacedOnly` | `false` | dungeon and structure spawners age too, not only hand-placed ones |
| `onlyCountKilled` | `false` | spawns count, so a farm that leaves mobs alive still wears the spawner down |
| `blacklistMaxSpawnCount` | `50` | the spawner breaks after 50 spawns |

Apothic Spawners stays installed and keeps its own spawner controls; ageing only
removes the block once the count is reached, it does not change spawn rates.

## Chunksmith

Chunksmith can start a chunk pregeneration run when a world loads. The pack ships
`config/chunksmith/config.json` with `worldEnterPregen = false`, so joining a
world no longer starts the 4096-block circle pregen or freezes the world while
it runs. The log line `world-enter pregen started` should not appear any more;
manual pregen commands still work.

`worldEnterLod` only decides whether LOD is built during that world-enter run,
so it has no effect while `worldEnterPregen` is off.

The second switch the pack pins is `lodFromExploredChunks = false`. With the
default `true`, Chunksmith 4.9.0 converts every saved and unloaded chunk section
into its own LOD store on the Server thread (`ExploredLodGuard.onSave` and
`onUnload` -> `CsLodExtractor.extractSection`). That extraction took 20.25 s,
16.9 % of the 120 s capture from 2026-12-19 (see
[performance.md](performance.md#locating-a-tick-lag-source)), mostly in
`BlockStateParser.serialize` and palette lookups; it was 88 % of chunk-save time.
`ExploredLodGuard.take()` returns immediately when the switch is `false`, so
saved chunks only pay vanilla serialisation again. Chunksmith's manual pregen and
`/cs` commands stay available, but the explored-chunk LOD store is no longer fed
from saves and unloads, so its in-band LOD transfer only has chunks from the
other paths. Distant Horizons keeps building its own LODs. The rest of the
generated config (I/O throttle, auto-pause, LOD settings) stays at the values
Chunksmith wrote. Per-world `tasks/` and `chunksmith-lod.properties` are runtime
state and are not shipped.

## Storage: quick stack

Quick Stack Inventory sends matching items from the player's inventory into
nearby containers on a keypress, which Sophisticated Inventory Interactions does
not cover: its transfer buttons only act on the container that is already open.
`config/quickstack-common.toml` pins the behaviour that matters:

| Setting | Value | Why |
| --- | --- | --- |
| `radius` | `8` | blocks scanned around the player, far enough for a row of chests, short enough not to reach the next room |
| `min_slots` | `9` | skips furnaces (3 slots) and brewing stands (5), keeps chests, barrels and Sophisticated Storage |
| `button_offset_x`, `button_offset_y` | `176`, `120` | the `QS` button sits just right of the inventory panel, clear of the vanilla slot grid |

The scan goes through the NeoForge `IItemHandler` capability, so modded storage
counts as a target. Items move only into containers that already hold a matching
item and only where there is room; the hotbar is never emptied.

The mod default is `V`, but sighmonk's Summons owns that key, so
`config/defaultoptions/keybindings.txt` moves `key.quickstack.quick_stack` to `Z`. On
foot `Z` is otherwise unused; riding an Icy's horse the gear-down action is on
`Ctrl+Z`, so the two no longer collide, but the `QS` button in the inventory screen
is still the cleaner option in the saddle. The dump modifier stays `Left Shift` and
clears the unmatched remainder into containers assigned with `Z` + right click.

## Backpack weight

`kubejs/server_scripts/sighmonk_backpack_weight.js` counts every Sophisticated
Backpack the player carries: inventory, offhand, the Curios `back` slot and
backpacks nested inside another backpack with Inception. One backpack is free;
each extra backpack adds three levels of hidden `minecraft:slowness`, and from
four backpacks on the same refresh also applies hidden `minecraft:weakness` III
and `minecraft:mining_fatigue` I every 10 ticks:

| Backpacks | Slowness | Extra |
| --- | --- | --- |
| 0-1 | none | normal movement |
| 2 | IV (-60%) | heavy slow |
| 3 | VII (-105%) | cannot walk without a speed buff |
| 4 | X (-150%) | Weakness III, Mining Fatigue I |
| 5+ | +3 levels per extra backpack (5 = XIII, 6 = XVI, ...) | Weakness III, Mining Fatigue I |

The count stops at 16 backpacks, where Slowness XLVI (-690%) outpaces any
survival Speed buff. Creative and spectator players are exempt. The effects are
refreshed with a 20-tick duration, so they fade within a second after dropping
back to one backpack. The tutorial quest description also warns about the
penalty.

## Maps: Xaero's minimap and world map

The point is to keep navigation and waypoints while removing radar-style
information about entities and players. Cave mode stays on so both maps follow the
layer the player is on:

| Setting | Value | Why |
| --- | --- | --- |
| `display_radar` | `false` | no entity dots around the player |
| `tracked_players_on_minimap`, `tracked_players_in_world` | `false` | no player tracking or world markers |
| `minimap_cave_mode_allowed`, `minimap_auto_cave_mode` | `true`, `2` | automatic cave view under a 3x3 solid ceiling, so the Nether shows the player's layer instead of the bedrock roof and the Overworld shows caves when underground |
| `minimap_display_redstone` | `false` | redstone is not highlighted through the map |
| `cave_mode_allowed`, `auto_cave_mode` (world map) | `true`, `-1` | the full map uses the same cave mode as the minimap |
| `display_minimap_radar`, `display_tracked_players` | `false` | no radar or player layer on the world map |
| `load_new_chunks` (world map) | `false` | the map only records chunks the client actually had loaded, so chunk preloading and Distant Horizons cannot fill in terrain nobody visited |
| `map_teleport_allowed` | `true` | the map may run its `/tp` format, which only works for players with operator rights |
| `discovered_waystone_waypoints`, `other_waystone_waypoints` | `false` | Waystones no longer add their own map waypoints, because the Waystones2Waypoints2 mod already does, and both together produced duplicates |
| `unlimited_zoom_in`, `unlimited_zoom_out` | `true` | the world map zooms as far in and out as the player wants, instead of stopping at the default limits |

Coordinates, waypoints, deathpoints, biome names and the explored-terrain map stay
enabled - those are navigation tools, not information the player has not earned.
Unlimited zoom-out does not reveal unvisited terrain either: `load_new_chunks` is
still off, so the map only has the chunks the client actually loaded.
The minimap HUD shows coordinates, biome and real-world time
(`info_display_config/default.cfg.txt`). Its corner comes from
`config/xaerohud.txt`, the file Xaero writes when a HUD module is dragged or a
placement preset is applied; it ships the minimap as
`x=0;y=0;fromRight=true;fromBottom=false`, which is the top-right preset. The
file holds the confirmed transform per module, so dragging the minimap in game
and syncing the resulting file back into `config/` is how the default changes.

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

### Mobs that carry their own bossbar

`config/jade/hide-entities.json` is Jade's own ignore list
(`WailaClientRegistration.reloadIgnoreLists` reads `jade/hide-entities.json` into
`hideEntities`, and `RayTracing.canBeTarget` skips any entity type in it). It ships
the vanilla defaults plus the entity types whose bossbar already prints the same
health bar, so the overlay does not repeat it:

| Entity | Why it is listed |
| --- | --- |
| `fiw_bosses:boss` | the single entity FIW Bosses spawns for all four `sighmonk_apocalypse_*` arenas and `sighmonk_ender_dragon_reborn`; it owns a `ServerBossEvent` |
| `minecraft:wither`, `minecraft:ender_dragon` | vanilla bossbars |
| `cataclysm:*` (eight types) | `CMBossInfoServer`, and `cataclysm-client.toml` keeps `custombossbar` on |
| `mowziesmobs:sculptor`, `:umvuthi`, `:frostmaw`, `:ferrous_wroughtnaut` | the only Mowzie's entities whose `hasBossBar()` can be true |

`entity_health` is untouched, so every other mob keeps the readout. The list also
accepts `/regex/` entries, which is the cheap way to add a family of bosses later.

## Relic tooltips

Relics 0.12.13 builds the relic name itself: `RelicStyle#getItemNameColors` in
`relics-1.21.1-0.12.13.jar` turns every character into a colour of an animated
gradient, and the same per-item styles own the tooltip border, background and frame
texture. None of that is configurable - the only file the mod generates is
`config/relics.yaml`, which holds `enabledAutoScale`, `enabledExtendedConfigs` and the
two entity/attribute blacklists. The rest of the tooltip is already plain: the mod
appends a blank line, a `GRAY` "Hold [key] to research..." hint and another blank
line, and the description itself lives in the research screen, not in the tooltip.

`kubejs/client_scripts/sighmonk_tooltips.js` flattens the name line back to the
item's rarity colour: a `#relics:relic` entry registers a dynamic tooltip handler
that rebuilds line 0 as plain `LIGHT_PURPLE` text. Every Relics relic is
`Rarity.EPIC`, so that is its vanilla rarity colour. The lines Relics adds stay as
they are. The border, background and frame gradient are drawn from Java styles and
cannot be changed by a config or resource file; removing those needs a mixin.

Relics 0.12.13 registers 26 items and ships 25 `item.relics.*` entries: the Astral
Satchel, added in 0.12.13, has no en_us name in any of the mod's seven language
files, so the inventory, EMI and the research screen showed
`item.relics.astral_satchel`. The script adds that one key through
`ClientEvents.lang('en_us', ...)` instead of a resource pack, because the pack
already ships this file. A key added here wins over the mod's own lang file, so the
line can be dropped once the mod translates the item itself. `phantom_block` needs
no entry of its own: it is a `BlockItem`, so it resolves through
`block.relics.phantom_block`, which the mod does ship.

## Villager names

`config/serilum/villagernames/customnames.txt` holds 100 fantasy names; the mod
splits the file on `[,\r?\n]+`, so one name per line or a comma-separated list both
work. `villagernames.json` keeps `useCustomNames = true` and
`useBothCustomAndDefaultNames = false`, which means the vanilla name list is never
used and every villager gets a fantasy name. Adding names is a plain text edit plus
a sync; no mod rebuild is involved.

## Client defaults: graphics and keybinds

`config/defaultoptions/options.txt` is a full `options.txt` without key bindings,
handed to Default Options; key bindings live in `config/defaultoptions/keybindings.txt`,
which Default Options 21.1.8 reads instead of `key_` lines in `options.txt`. Both
apply on a fresh install; an existing instance keeps its own files. The pinned
version only ships the `save*` commands, so there is no `/defaultoptions load`; delete
the instance `options.txt` to re-apply the defaults.

Graphics baseline: `renderDistance 8`, `simulationDistance 8`, `maxFps 120`,
`guiScale 5`, `bobView true`, fancy graphics with ambient occlusion on, vsync off,
brightness 100 and directional audio on; subtitles are off and the multiplayer
warning is skipped. Music sits at 0.3 while the other sound categories sit around
0.4. Sodium, Iris and Distant Horizons do the heavy lifting, so the vanilla values
stay modest on purpose.

Fullscreen is borderless: `fullscreen:true` in `options.txt` and
`config/cwb.json` pinning `fullscreenMode = BORDERLESS` with the
`minecraft:windowed` window type, so `F11` fills the screen without grabbing it
exclusively and alt-tab keeps working.

### Shaders

Iris ships with the pack and `scripts/sync-instance.ps1` installs one pinned shader:
it downloads `ComplementaryReimagined_r5.10.1.zip` from the official Modrinth CDN,
verifies its SHA-512, and only then writes it to `<instance>/shaderpacks/`. It also
sets `shaderPack=ComplementaryReimagined_r5.10.1.zip` and `enableShaders=false` in
`<instance>/config/iris.properties`, creating the file if the instance has none, so
shaders are off by default.

`config/iris.properties` is generated, not shipped: a packwiz override cannot carry
the shader zip, and a properties file pointing at a missing pack would be worse than
none. The zip never enters the repository or the `.mrpack` because Complementary
Reimagined is distributed by its author under a custom licence; the sync links to
the official file instead of redistributing it. `-DryRun` reports the download and
the two keys without touching the instance.

Turn shaders on with `F7`, through **Options -> Video Settings -> Shader Packs ->
ComplementaryReimagined_r5.10.1.zip**, or by setting `enableShaders=true` in
`config/iris.properties`. `maxShadowRenderDistance` stays at `16`, the value
`config/iris.properties` ships with, so the Distant Horizons setup keeps its
framerate.

### Distant Horizons

`config/DistantHorizons.toml` ships `rendererMode = "DISABLED"`, so Distant Horizons
does not draw LODs on a fresh install. To enable it, open the Distant Horizons
settings button in **Options -> Video Settings** and turn on **Enable Rendering**
(or set `rendererMode = "DEFAULT"` in `config/DistantHorizons.toml`). The rest of
the config is already tuned for the pack when a player opts in; see
[Alex's Caves and Distant Horizons](#alexs-caves-and-distant-horizons).

On first join, `kubejs/server_scripts/sighmonk_notice.js` prints a three-line chat
notice naming both optional toggles (shaders with `F7` or **Shader Packs**, Distant
Horizons with **Enable Rendering**). It waits five seconds, sets
`sighmonk_optional_visuals_notice` in the player's persistent data, and does not
repeat.

Keybinds are set to keep keyboard combinations unique. The mouse keeps its vanilla
LMB/RMB/MMB actions, MB4 casts the spellbook spell and MB5 pings a location. The
interesting ones:

| Action | Key |
| --- | --- |
| Open backpack | `Shift+E` |
| Open curios | `G` |
| Spyglass zoom | `` ` `` |
| Quests (Odyssey Quests) | `J` |
| Skills (Pufferfish) | `K` |
| World map / minimap settings / waypoint list | `M` / `Y` / `U` |
| World map settings | `Ctrl+M` |
| Waypoint at cursor / enlarge minimap | `B` / `Ctrl+Tab` |
| Spell wheel / cast spellbook spell | `R` / `MB4` |
| Ping location | `MB5` |
| Cataclysm ability, helmet, chest, boots | `C`, `Ctrl+C`, `Alt+C`, `Shift+C` |
| Iris shaders toggle, reload, pack screen | `F7`, `F8`, `F9` |
| Voice chat push-to-talk, mute | `O`, `N` |
| Summon orders / roster (sighmonk's Summons) | `V` / `Alt+V` |
| Horse call, rear, radial, gear, gear down, charge | `H`, `Shift+H`, `Shift+X`, `Shift+G`, `Ctrl+Z`, `Shift+B` |
| Relics active abilities / research relic | `Ctrl+R` / `Shift+R` |
| Apotheosis radial mining | `Shift+O` |
| Create nearby toolboxes / schematic focus | `Shift+V` / `;` |
| Quick stack to nearby containers / dump remainder | `Z` / `Shift+Z` |
| Weapon display settings (YDM's Weapon Master) | `F6` |

Bindings that only exist in a menu context (Create ponder on `W`, Sophisticated
transfer keys on `[` and `]`) are left at their mod defaults. Create's
nearby-toolboxes and schematic-overlay keys are the exception: both defaulted to
`Left Alt`, which the pack already uses for the Iron's spell bar modifier, so they
move to `Shift+V` and `;`. sighmonk's Summons owns `V` for its orders menu, with
`Alt+V` as the roster, and YDM's Weapon Master opens its item-visibility window on
`F6` because its own default is `V`. The generated keyboard
map is in [keybinds.md](keybinds.md); regenerate it with
`.\scripts\generate-keybind-map.ps1` after changing a binding.

## Load chatter

Five mods announce themselves in chat when a world loads. Four of them ship a
switch, so the value lives in the shipped config and the message never appears:

| Mod | Shipped setting | Message it drops |
| --- | --- | --- |
| StreamsReflowing | `welcomeMessage = false` in `config/streamsreflowing.properties` | the one-time stream notice |
| Terralith | `modules.intro_message = false` in `config/terralith.json` | its intro text |
| Alex's Caves | `generation.warn_generation_incompatibility = false` in `config/alexscaves-general.toml` | the "incompatible generation mod detected" warning, which fires for the shipped Tectonic/Terralith pair |
| Distant Horizons | `common.logging.warning.showModCompatibilityWarningsOnStartup = false` in `config/DistantHorizons.toml` | "partially incompatible mod detected: Alex's Caves", a false positive: `config/alexscaves-client.toml` already carries the documented fix |
| Distant Horizons (GC) | `common.logging.warning.showGarbageCollectorWarning = false` and `common.logging.warning.logGarbageCollectorWarning = false` in `config/DistantHorizons.toml` | "G1 Garbage collector detected": DH recommends ZGC, but this pack deliberately runs the JVM default G1 at 8 GB (see [performance.md](performance.md#budget)); switching to ZGC is an instance JVM-args change, not a pack change |

Horde Nights talks through a datapack function instead, so Paxi overrides it. The
same datapack already silences the two mods that used to be the only ones:

| Function | Override |
| --- | --- |
| `endfight:load` | empty function |
| `villager_heal_golem:load` | the same scoreboard setup minus the `tellraw` |
| `h-nigh:ref/tellraw/load` | empty function; Horde Nights' own `h-nigh:load` init still runs |
| `h-nigh:ref/tellraw/init` | empty function; the mod's `h-nigh:ref/init` still creates every objective, sets `rrc.init` to 13 and schedules this function |

They live in `config/paxi/datapacks/sighmonk-quiet-load/` and are listed in
`config/paxi/datapack_load_order.json`, so the override loads after the mod
datapacks and wins.

Horde Nights sends two separate chats. `h-nigh:load` (the `minecraft:load` entry)
calls `h-nigh:ref/init`, which does all the scoreboard setup, ends with
`scoreboard players set h-nigh rrc.init 13` and then
`schedule function h-nigh:ref/tellraw/init 1s` - that is the "Successfully
Initialized - Init v13" line. The same `load` schedules `h-nigh:ref/tellraw/load`
for the "Successfully loaded" line. Both `tellraw` functions now have a
comment-only body in the datapack, and both are scheduled, not called: the
initialisation cannot be cut short by silencing them. If horde nights ever stop
triggering, check `h-nigh.status` scores first; this override only removes text.

Alex's Caves still treats Tectonic as an incompatible generator, because its cave
biomes are placed with continentalness and depth noise that Tectonic remaps. The
pack only hides that message; if Alex's Caves biomes never show up in a world, the
fix is the placement ranges in `config/alexscaves_biome_generation/*.json`, not this
toggle.

## Idle datapack ticks

Two datapack-style mods run their whole tick body every `minecraft:tick` even when
the entities they manage do not exist. The 2026-12-19 profile measured datapack
tick functions at 8.80 s, 7.3 % of the Server thread, mostly world-wide entity
selectors that matched nothing while the player was exploring the Overworld.
`config/paxi/datapacks/sighmonk-tick-guards/` is listed last in
`config/paxi/datapack_load_order.json`, so it wins over the mod datapacks, and
overrides two functions without removing gameplay:

| Function | Override |
| --- | --- |
| `endfight:tick` | runs the full EDF Remastered 5.0.2 body (`sighmonk:edf_tick_live`) only while an Ender Dragon or the EDF miniboss is loaded, and runs the dead-dragon cleanup (`sighmonk:edf_tick_cleanup`) once when both are gone; the monument-marker settle still runs every tick |
| `vanillapluscarts:tick` | keeps `forceload remove all` every tick, then runs the speed and forceload body (`vanillapluscarts:tick_carts`) only while a `minecraft:minecart` or `minecraft:chest_minecart` is loaded in any dimension |

The `endfight:tick` guard keeps its state in the `sighmonk_tick` scoreboard
objective created by `sighmonk:tick_guards_load` (added through the
`minecraft:load` function tag); the load function starts its `#live` flag at 1,
so the first tick after a load runs the cleanup once and releases the flag when
no dragon or miniboss is loaded. The guard still calls the upstream functions
(`endfight:dragon_init`, `endfight:dragon`, the music and bossbar logic)
unchanged. The `vanillapluscarts:tick` override leaves with `return fail` while
no cart exists, so `tick_carts` never runs twice. Horde Nights and the Incendium
clocks are left untouched because they are active gameplay systems. Details of
the profile are in [performance.md](performance.md#locating-a-tick-lag-source).

## Bosses and the Eye Hunt

The full route is in [bosses.md](bosses.md). The behavioural files are:

- `config/eyeconfig.json` - every End Remastered eye has `remove_defaults: true`,
  so no chest, structure or vanilla mob supplies it.
- `config/EndRemastered-NeoForge/endrem.json` - `IS_CRYPTIC_EYE_OBTAINABLE` and
  `IS_EVIL_EYE_OBTAINABLE` are off, vanilla Eye of Ender insertion/throwing is
  disabled, and `EYE_BREAK_PROBABILITY` is `100` so eyes always survive a throw.
- `kubejs/server_scripts/sighmonk_bosses.js` - removes the three crafted eyes,
  spawns the boss eye item on the boss death, fires the shared-credit quest dummies
  for the eighteen boss quests and the first dragon, sets the first-dragon flag and
  clears leftover arena crystals after a vanilla dragon death. The Dragon Crystal
  ritual, anchor checks, portal seal, advancement and tier progression live in the
  `sighmonk-bosses` mod. It grants no skill points.
- `kubejs/server_scripts/sighmonk_playtest.js` - the playtest endgame. It adds the
  four trophy recipes, swaps the ritual's Fiw shim for a real Ender Dragon, scales
  health, damage, size and speed by tier, restores the exit portal, credits the
  trophy quest dummies, and blocks vanilla end-crystal respawn. See
  [playtest.md](playtest.md).
- `wip/config/fiw_bosses/bosses/sighmonk_ender_dragon_reborn.json` - the custom
  final dragon. Fiw Bosses validates it at load time; `/boss validate` reports
  problems. It also carries the `tier_2`-`tier_12` difficulty variants. Its reward
  hook only fires the `sighmonk_final_dragon` Heracles dummy, so the kill pays quest
  tokens. Staged in `wip/`, not shipped in the playtest build; the playtest ritual
  uses `playtest_reborn_shim.json` and a real dragon instead.
- `config/fiw_bosses/bosses/playtest_reborn_shim.json` - the only Fiw boss in the
  playtest build. It keeps the `sighmonk_ender_dragon_reborn` id so the mod's
  ritual command succeeds; KubeJS discards it two ticks later and spawns the real
  dragon.
- `wip/config/fiw_bosses/bosses/sighmonk_apocalypse_*.json` - the four apocalypse
  bosses. Each one is summoned with its colour sigil and always drops its matching
  core; the cores craft the Dragon Crystals. Staged in `wip/`, not shipped in the
  playtest build.
- `config/paxi/datapacks/sighmonk-boss-arenas/` - the Wither Mausoleum structure,
  its loot and the `/sighmonk locate` boss locator.
- `config/sparsestructures.json5` - keeps the global structure spread at `2` but
  gives the boss structure sets their own factors; the Nether arenas use `0.5`.
  The full table is in [boss-arenas.md](boss-arenas.md).

The eye drop is deliberately outside `LivingDropsEvent`. Multiplayer Bosses
cancels that event for bosses in co-op and rolls per-player loot instead; an eye
inside the event would disappear. The KubeJS drop keeps one eye per boss while
Multiplayer Bosses keeps its per-player loot bags.

## Raids and illagers

Illager Invasion and Raids: Enhanced are the two raid-content mods; they are pinned
in `mods/` and shipped with explicit configs instead of generated defaults.

- `config/illagerinvasion-server.toml` - nine illager types. Eight join village
  raids (`alchemist`, `sorcerer`, `illusioner`, `basher`, `necromancer`,
  `inquisitor`, `provoker`, `archivist`); `invoker` stays out because it is a boss
  with its own bar. `platinum_trim_effects = true` keeps the trim bonuses.
- `config/raidsenhanced/raidsenhanced.json` - raid drills and the zapper staff and
  handcannon. Drills spawn at most two raiders per burrow and burrow twice, so the
  extra variety does not turn a raid into a spawn-fest. Weapon damage and cooldowns
  keep their defaults.

The two mods fill the gap left by vanilla raids: Illager Invasion adds the missing
illager roster and Raids: Enhanced adds a mid-raid encounter. Bosses and the Eye
Hunt remain the difficulty ceiling; the raid configs deliberately stay below it.

## Classes and summons

The fourteen Pufferfish categories (one base tree, one dragon tree, four class trees
and eight subclass trees) are documented in [progression.md](progression.md). Quest
rewards grant `sighmonk_tokens:skill_token` items from the `sighmonk-tokens` mod; the
token menu writes the chosen amount into one tree and never into another. Tokens are the
only repeatable point source: dragons pay quest tokens rather than points, and the
Draconic Legacy gates are bought with `sighmonk_tokens:dragon_token`, which no other
tree accepts. The respec item
and the advancement tracker live in `kubejs/`. The part that is
behavioural config here is the summon setup that makes the Summoner class readable:

| File | Setting | Why |
| --- | --- | --- |
| `config/irons_spellbooks-client.toml` | `[Summons] ownedSummonsGlow = true` | your summons get an outline, so you can tell them from a mob in a crowd |
| `config/irons_spellbooks-server.toml` | `[Misc] canAttackOwnSummons = false` | a player cannot damage their own summons, so no accidental cleave kills |

Mobility comes from Iron's Spells (dash and blink spells) and the spellbook, not
from a separate dodge mod, so `combat_roll` is not shipped.

## Pack-owned visuals

`config/paxi/resourcepacks/sighmonk-resources/` is the pack's own resource pack and
the Paxi mechanism for the skill trees: thirteen 16x16 noisy tiles under
`assets/sighmonk/textures/gui/skills/` (the `dragon` tab reuses `base.png`),
referenced by `category.json` as `sighmonk:textures/gui/skills/<id>.png`. The
Arcanist, Spellslinger and Archmage tiles are muted indigo, slate and plum instead
of the old bright gradients. It is the last entry in `resourcepack_load_order.json`,
which makes it the highest-priority pack: Paxi applies the array in order and places
each later entry above the previous one, so the last entry is the top of the in-game
list. The bundled third-party packs and their relative order are documented in
[modpack.md](modpack.md#resource-packs).

Paxi force-loads every pack in `config/paxi/resourcepacks`, so no `options.txt` entry
and no manual pack selection is involved; `config/paxi/resourcepack_load_order.json`
holds the ordering file Paxi reads on startup.

Stay True's bushy leaves use nine shared parent models
(`assets/minecraft/models/block/leaves_cross*.json` and
`leaves_cross_spruce*.json`) that add two rotated `#bushy` planes to every leaf
cube. The planes run from y -6/-8 to 22/24 and x/z -7..25, so neighbouring leaf blocks
overlap and z-fight, visible as flicker while the camera moves (#531).
`sighmonk-resources` ships those nine parent models as the cube element only, keeping
Stay True's face layout (`#all`, tintindex and cullfaces, and `#top`/`#bottom` on the
spruce parents); Stay True's leaf textures and per-block model variants stay in
charge, and the `#bushy` textures in the zip are left unreferenced.

The pack no longer ships the extensionless
`assets/minecraft/gui/advancements/backgrounds/adventure` texture: only Cozy's
Improved Wolves and Cats pointed their advancement tab at that id, and both mods were
removed in #530.

Stay True gives many blocks weighted random blockstates: a base model plus numbered
`...1` to `...N` models with their own Stay True textures. BetterVanillaBuilding loads
above Stay True and replaces only the shared base texture (for example
`polished_andesite.png` becomes a brick pattern), while Stay True's numbered textures
stay visible, so the block randomly swaps between the two packs' styles (#541).
`sighmonk-resources` overrides the base texture of the 40 affected blocks with Stay
True's texture, so the vanilla-like Stay True look is the default. `dirt` is the
exception: BetterVanillaBuilding ships a `dirt.png` that matches its grass block,
while Stay True's base `dirt` and numbered `dirt1`..`dirt12` variants do not, so the
pack ships BetterVanillaBuilding's `dirt.png` and overrides `models/block/dirt1` to
`dirt12` with `minecraft:block/dirt`, making every weighted dirt variant render the
same BetterVanillaBuilding texture. Where Stay True does not ship the base texture (`andesite`,
`cobbled_deepslate`, `deepslate_coal_ore`, `mossy_cobblestone`), the override uses
the highest-weighted Stay True variant (`andesite6.png`, `cobbled_deepslate1.png`,
`deepslate_coal_ore1.png`, `mossy_cobblestone1.png`). The other affected blocks are
the wood planks (`acacia`, `birch`, `cherry`, `crimson`, `dark_oak`, `jungle`,
`mangrove`, `oak`, `spruce`, `warped`), `cracked_deepslate_bricks`,
`cracked_stone_bricks`, the `deepslate_bricks`, `deepslate_tiles` and
`deepslate_*_ore` family, `coarse_dirt`, `end_stone_bricks`, `granite`, `lapis_ore`,
`nether_bricks`, `red_nether_bricks`, `polished_andesite`,
`polished_blackstone_bricks`, `polished_diorite`, `polished_granite`, `red_sandstone`,
`sandstone`, `stone_bricks` and `tuff`. The same override set covers
`dirt_path_top.png` and `dirt_path_side.png`, and `sandstone_bottom.png` and
`red_sandstone_bottom.png` (copied from Stay True's `sandstone.png` and
`red_sandstone.png`), because the BetterVanillaBuilding models use those extra face
paths. `models/block/bookshelf2.json` and `bookshelf3.json` override to
`minecraft:block/bookshelf`, so BetterVanillaBuilding's random bookshelf blockstate
renders Vanilla Tweaks' 3D bookshelf model for every variant instead of mixing it
with BetterVanillaBuilding's cube models.

The ownership rule:

- Assets that ship inside a mod jar (models, textures, lang, sounds) stay there; the
  pack only overrides a path when the mod cannot or should not change it.
- Pack-authored visuals and licensed overrides live in
  `config/paxi/resourcepacks/sighmonk-resources/`. New pack-owned art goes there, not
  into `kubejs/assets/`, unless KubeJS must own it because it registers the item.
- Every third-party pack or texture that stays has an entry in
  [CREDITS.md](../CREDITS.md) with its licence; nothing is copied in without a
  redistribution answer.
- Every pack in `resourcepacks/` (folder or `.zip`) must appear in
  `resourcepack_load_order.json` and vice versa; `scripts/validate.ps1` fails the
  build otherwise.


## Overlapping names

Language files merge across resource packs, so a pack that ships only the changed keys
renames blocks without touching models, textures or recipes. `sighmonk-resources`
disambiguates every same-name block pair the cross-mod audit found:

| Block | Vanilla or pack name | Shipped name |
| --- | --- | --- |
| `regions_unexplored:maple_*` (blocks, boat and chest boat) | Maple ... | Autumn Maple ... (`Stripped Autumn Maple Log/Wood`, `Autumn Orange/Red Maple Leaves` included) |
| `twigs:azalea_flowers` | Azalea Flowers | Azalea Blossoms |
| `subterrous:andesite_pillar`, `diorite_pillar`, `granite_pillar` | Andesite / Diorite / Granite Pillar | Subterrous Andesite / Diorite / Granite Pillar |
| `alexscaves:limestone`, `limestone_chiseled`, `limestone_pillar`, `limestone_slab`, `limestone_stairs`, `limestone_wall`, `smooth_limestone`, `smooth_limestone_slab`, `smooth_limestone_stairs`, `smooth_limestone_wall` | Limestone family | Cave Limestone family (`Chiseled Cave Limestone`, `Cave Limestone Pillar`, ...) |
| `immersive_weathering:silt` | Silt | River Silt |
| `ecologics:thin_ice` | Thin Ice | Fragile Ice |
| `regions_unexplored:icicle` | Icicle | Cave Icicle |
| `regions_unexplored:bamboo_leaves` | Bamboo Leaves | Wild Bamboo Leaves |
| `regions_unexplored:mossy_stone` | Mossy Stone | Mossy Rock |
| `create:rope` | Rope | Pulley Rope |

_Regions Unexplored_ keeps every id, recipe and biome (`maple_forest` stays "Maple
Forest"); only display names change. The maple keys cover the whole family, including
the stripped logs/wood and orange/red leaves that share Ecologics' names, so a recipe
viewer shows two different wood sets instead of two rows called "Maple Planks".
The same pattern resolves the Subterrous pillars against Create's, Alex's Caves
limestone against Create's stone palette, Immersive Weathering silt against Twigs',
Ecologics thin ice against Immersive Weathering's, Regions Unexplored's icicle,
bamboo leaves and mossy stone against the other mods' blocks, and Create's rope
against Farmer's Delight's.

Where one mod ships a full family or weathering system and another only a partial
copy, the pack hides the redundant ids from recipe viewers
(`c:hidden_from_recipe_viewers` in `kubejs/server_scripts/sighmonk_unification.js`)
and removes their duplicate recipes:

| Redundant ids | Canonical set | What the cleanup does |
| --- | --- | --- |
| `twigs:cut_amethyst` | `subterrous:cut_amethyst` | hidden; all Twigs recipes outputting it removed |
| `twigs:cracked_bricks`, `twigs:mossy_bricks`, `twigs:mossy_brick_slab`, `twigs:mossy_brick_stairs`, `twigs:mossy_brick_wall` | Immersive Weathering brick set | hidden; all Twigs recipes outputting them removed |
| `cataclysm:prismarine_brick_wall` | `immersive_weathering:prismarine_brick_wall` | hidden; `cataclysm:prismarine_brick_wall` recipe removed |
| `ecologics:thin_ice` recipe only | `immersive_weathering:thin_ice` | shaped recipe removed; the block stays placeable and generated, renamed Fragile Ice |
| `regions_unexplored:mossy_stone` shapeless recipe only | `immersive_weathering:mossy_stone` | stone-and-vine shapeless recipe removed; smelting/blasting recipes stay and the block keeps the Mossy Rock name |

`twigs:azalea_flowers` is the decoration block Twigs generates in flowering azalea
patches, while `ecologics:azalea_flower` is an ingredient in Ecologics' own
flowering-azalea wood recipes. Both stay usable; only the Twigs name changes.
The existing Twigs tuff duplicates are hidden and stripped of recipes the same way.

Blocks that share a name but not a role are left alone: `regions_unexplored:bamboo_sapling`
against the hidden vanilla block of the same name.

## Regions Unexplored biomes

`config/regions_unexplored/common.json` is the mod's own config, shipped as plain JSON
because it is also read as JSON5, and because `validate.ps1` parses every `.json` file.
The mod fills in its defaults for every key the file omits, so the file lists only the
overrides:

`config_version` must match the mod's `CURRENT_VERSION`, which is 2 for Regions
Unexplored 0.6.3. A lower value sends the file through the mod's own migration, and
that migration writes into the immutable map the JSON decoder produced, so the mod
throws `UnsupportedOperationException` during construction and the whole game fails to
load. A file the mod generates itself always carries the current version, so the bug
only shows up for a shipped config.

| Biome | Why it is off |
| --- | --- |
| `regions_unexplored:steppe` | same name as `terralith:steppe` |
| `regions_unexplored:shrubland` | same name as `terralith:shrubland` |
| `regions_unexplored:gravel_beach` | same name as `terralith:gravel_beach` |

The five Nether biomes and the four cave biomes added by the mod still generate
alongside Incendium and Alex's Caves. Turning those off is the same
`biome_placements` entry with `"enabled": false`; a Nether biome also needs
`"dimension": "minecraft:the_nether"` when it keeps generating, because the field
defaults to the overworld.

## Boss Checklist

Boss Checklist writes `config/boss_checklist/` on first launch with every toggle at
its default, so without shipped files every player picks their own. The pack ships
the whole folder, generated by a real launch and then reviewed rather than written
from memory:

| File | What it decides |
| --- | --- |
| `boss_checklist-client.json` | the complete client file: `progressionMode: true` and `searchBarEnabled: true`, plus the mod's own values for the open button, progress bar, statistics tab, health and armor display, animations and the inventory button |
| `boss_checklist-server.json` | `saveBossKillerName: true`, `statisticsEnabled: true` and `asyncLogic: false` |
| `wip/config/boss_checklist/override/bosses.json` | one custom entry, `fiw_bosses:boss`, placed last in the list (`position: 199`); staged, not shipped in the playtest build |
| `wip/config/boss_checklist/override/server_bosses_ids.json` | the same id in the server-side list, so a kill of that entity is recognised and broadcast; staged, not shipped in the playtest build |
| `wip/config/boss_checklist/override/en_us.json` | name, mod label, summon and description text for the entry; staged, not shipped in the playtest build |

Progression mode is on because it is the whole point of a progression pack: an
undefeated boss shows its spawn information only, so the checklist spoils neither
loot nor later fights. The search bar is on because the list already has 228 built-in
entries, and searching by name or id is the only practical way through it. Everything
else keeps the mod's default, so the pack only pins choices a player would otherwise
have to make on every install.

The server file ships too. Its three values are the mod's defaults, so nothing
changes today, but they are the switches that decide what a shared world records:
who is credited with a kill, whether per-boss attempts, damage tables and fight
durations are stored, and whether that bookkeeping runs off-thread. Pinning them in
the pack keeps a shared world behaving the same for every player and makes a future
mod default change visible in review instead of silently altering server data.

### The custom entry

`override/` is the mod's own extension point, not a documented datapack format:
`BossRegistry.reload()` appends `override/bosses.json` to its built-in list,
`ServerBossIdsLoader.load()` appends `override/server_bosses_ids.json`, and
`ClientLanguageMixin` injects `override/en_us.json` into the language map. The
in-game editor writes the same three files, so a player edit overwrites them locally
and the next sync restores the pack version.

The pack registers one entry, `fiw_bosses:boss`, named "Apocalypse & Dragon Bosses".
In the playtest build the three override files are staged in `wip/`, so the entry is
not shown while the five fights are disabled.

That is the maximum the mod allows: Fiw Bosses registers a single boss entity type
and picks the encounter from the definition (`baseEntity: "custom"` plus
`renderEntity`), so all five files in `config/fiw_bosses/bosses/` spawn the same
entity. Boss Checklist keys rendering, defeat detection and the server id list by
entity type, and drops any definition whose id is not a registered entity type. Per
boss rows for the four sigil bosses and the Ender Dragon Reborn cannot exist, and
adding their `sighmonk_*` definition ids would only be discarded at load time.

Not shipped, deliberately:

- **Per-boss rows or progress.** One checkbox covers all five custom fights and ticks
  on the first kill. Splitting it needs either five entity types from Fiw Bosses or a
  Boss Checklist feature that does not exist in 5.4.0.
- **The `sighmonk_bosses:red_boss`-style entities.** That mod's four entity types are
  registered but nothing in the pack spawns them, so listing them would advertise
  bosses that never appear.
- **A drop list.** The custom bosses drop tier- and variant-dependent loot from
  `config/fiw_bosses/bosses/`, so an empty list is more accurate than a partial one.
- **A custom icon.** The entry keeps `broken_model: false` and renders the Fiw Bosses
  entity model like every other summary. A 100x100 PNG would need
  `broken_model: true` plus a Paxi resource pack with
  `assets/boss_checklist/textures/gui/bosses/fiw_bosses_boss.png`.

The sixteen Eye Hunt bosses are untouched: the mod's own list already carries them
(Cataclysm, Mowzie's, Bosses of Mass Destruction, Iron's Spells and the rest), and
the pack adds no duplicate definitions for any of them.




## Apotheosis rarity balance

Apotheosis is the pack's item-power layer: affixes, sockets and rarity decide how much
of a character's strength comes from loot rather than from skill points. The mod's own
rarity definitions ship seven affixes on a mythic item and five on an epic, which is
more than a finished class tree adds.

`config/paxi/datapacks/sighmonk-apotheosis-balance/` overrides the five
`data/apotheosis/rarities/*.json` files, loaded last by
`config/paxi/datapack_load_order.json` so it wins over the mod:

| Rarity | Affixes before | Affixes after | Sockets | Durability | Notes |
| --- | --- | --- | --- | --- | --- |
| common | 1 | 1 | - | - | unchanged |
| uncommon | 2 | 2 | 1 | - | unchanged |
| rare | 3 | 3 | 1 | yes | unchanged |
| epic | 5 (+1 chanced) | 4 (+1 chanced) | 1 | yes | one guaranteed affix removed |
| mythic | 7 | 6 | - | - | one guaranteed affix removed, the two `select` slots stay |

Rarity weights (`haven`/`frontier`/`ascent`/`summit`/`pinnacle`) are untouched, so
epic and mythic still appear at the same depth - only their ceiling is lower. The
`chanced` rule keeps the same probability, so a lucky roll can still reach the old
count.

This is a first pass aimed at narrowing the gap between an epic drop and a fully
invested build; it has not been playtested against a finished character.


## EMI

`config/emi.css` was generated by EMI 1.1.24 (`dev.emi.emi.config.EmiConfig`) and
then edited in two places. Every key in it is a `@ConfigValue` name from that class,
so the file is EMI's own schema rather than a hand-written guess; EMI rewrites the
file on every launch, which is why the pack ships the complete file instead of a
short list of overrides.

What changed:

| Key | Default | Pack | Effect |
| --- | --- | --- | --- |
| `ui.empty-search-sidebar-focus` | `none` | `empty` | the search sidebar shows the blank `empty` page while the search bar is empty, instead of leaving the index in place |
| `ui.right-sidebar-pages` | `index, craftables` | `empty, index, craftables` | adds the blank page EMI's own `presets.low-distraction` uses and puts it first, so it is the page on show the first time the inventory opens |

Page order matters: the panel opens on the first page listed and EMI only switches
pages when the search bar gains or loses focus or its text changes, so `empty` has to
come first for the quiet default to survive a game restart.

The index and craftables pages stay configured, so search results still render in
the right sidebar (`general.search-sidebar-focus` is `index`), and clicking the
vanilla recipe book still opens craftables: `ui.recipe-book-action` is
`toggle-craftables`, which focuses the craftables page when it is not the one on
show. Nothing else is overridden: the left favourites sidebar keeps its default
`favorites` page, so it shows nothing but its header until a player pins something,
and no recipe tree is opened by the config.

The blank `empty` page is not free: EMI still draws its small page arrows and
"page 1/1" label above the empty panel, because a page that exists is a page the
panel believes is visible. There is no key that removes that row, and no key that
starts EMI collapsed rather than hidden, so Ctrl+O (`binds.toggle-visibility`, which
hides all of EMI and brings it back) is the fallback. It is EMI's own keybind, not a
Minecraft one, so it does not appear in [keybinds.md](keybinds.md).

Deleting `config/emi.css` restores EMI's defaults; the mod regenerates the file on
the next launch.

### Addons

All six addons are EMI plugins that register recipe categories, not sidebar pages,
so none of them adds a panel to the inventory and none is disabled here:

| Addon | What it adds | Cost |
| --- | --- | --- |
| EMI Loot | a loot-table recipe category parsed from chest, block, mob, gameplay and archaeology loot | the largest of the six: every parsed loot table becomes an `EmiRecipe` |
| EMI Ores | ore-generation info pages per ore block, plus biomes in the index | moderate; `add_biomes_to_index` also extends the index |
| EMI Enchanting | an enchanting recipe category | small |
| EMIffect | status-effect info pages | small |
| EMI Professions | villager profession trade pages | small |
| Extra Mod Integrations | EMI integration for the other mods in the pack | small |

None of these can be switched off from `emi.css`; removing one is a
`mods/*.pw.toml` change plus a `CREDITS.md` regeneration, so it belongs in its own
change, not in this config.

## Jake's Build Tools items

Jake's Build Tools (`mr_jakes_buildtools`) is a data and resource pack mod jar with
no Java item classes. Its 15 tools were vanilla carrier stacks - warped fungus on a
stick for the click tools, iron pickaxe for the hammer, carved pumpkin for the
hardhat, rabbit foot for the item magnet, ladder for the rope ladder and bundle for
the void bundle - with `custom_name`, `custom_model_data` and `custom_data`
components applied by the recipes. Recipe Item Sync used to publish those stacks as
display-only virtual EMI entries, and it was removed once the tools became real
items.

`kubejs/startup_scripts/sighmonk_jbt.js` registers the 15 items in the
`mr_jakes_buildtools` namespace with the same default components and model data:
the ten click tools, hardhat, item magnet, hammer, rope ladder and void bundle.

- The ten click tools get a `.use` callback that awards `Stats.ITEM_USED` so
  JBT's item-stat objectives advance.
- `hardhat` equips into an empty head slot on right-click through
  `kubejs/server_scripts/sighmonk_jbt.js`; `CustomHeadLayer` renders any head item
  with its item model.
- `hammer` is a KubeJS pickaxe with 1800 durability, so breaking blocks awards the
  item-used stat.
- `rope_ladder` is a custom `BlockItem` on `minecraft:ladder` that stacks to 64, so
  placement and block logic keep using the vanilla ladder block.
- `void_bundle` is a custom `BundleItem` with the zero-nutrition food component JBT
  relied on for the `minecraft:using_item` trigger.

Item models are generated at startup from JBT's old parent models, including the
`custom_model_data` overrides for the experience flask, mob bag, tape measure and
hardhat; `kubejs/assets/mr_jakes_buildtools/lang/en_us.json` names all 15 items and
`models/item/` holds the rope ladder and void bundle models.

JBT's gameplay logic is datapack functions and advancements keyed on component
data, so `config/paxi/datapacks/sighmonk-jbt-items/` retargets it to the real ids:

- The 15 `data/jbt/recipe/*.json` overrides output `mr_jakes_buildtools:*`, drop
  the carrier `custom_name` and keep the other components; the void bundle recipe
  supplies its food component.
- `advancement/mob_bag.json` checks the real mob bag id, and the visible
  advancement icons point at real items (the root icon is the iron trowel).
  `advancement/hammer.json` and `void_bundle.json` already match on `custom_data`.
- Every `function/*/give*.mcfunction` and the ladder and flask item references now
  use real ids; ladder block checks stay on `minecraft:ladder`.
- `loaded.mcfunction` adds `minecraft.used:mr_jakes_buildtools.<id>` objectives for
  the new items alongside the legacy carrier objectives; `player.mcfunction`,
  `click_check.mcfunction`, the hammer and ladder checks and `uninstall.mcfunction`
  reset or remove the new objectives too.

The datapack is listed in `config/paxi/datapack_load_order.json` before
`sighmonk-tick-guards`, after the mod datapacks, so the overrides win. Each of the
15 recipes now has its own real output attributed to Jake's Build Tools in EMI.
JBT's own recipe-unlock function still grants 14 of the 15 recipes; the Block
Wrench recipe is not granted to the recipe book but appears in EMI and crafts
normally.

## Incendium biome names

`Incendium_1.21.x_v5.4.4.jar` ships no `assets/` folder at all. Its language map is
empty, so every one of its eight Nether biomes renders as the raw key
`biome.incendium.<id>` - in the debug screen, in `/locate biome` output and as the
biome label on Xaero's minimap. The ids match
`data/incendium/tags/worldgen/biome/all_incendium_biomes.json` in the jar:

| Id | Shipped name |
| --- | --- |
| `incendium:ash_barrens` | Ash Barrens |
| `incendium:infernal_dunes` | Infernal Dunes |
| `incendium:inverted_forest` | Inverted Forest |
| `incendium:quartz_flats` | Quartz Flats |
| `incendium:toxic_heap` | Toxic Heap |
| `incendium:volcanic_deltas` | Volcanic Deltas |
| `incendium:weeping_valley` | Weeping Valley |
| `incendium:withered_forest` | Withered Forest |

All eight keys are added through `ClientEvents.lang('en_us', ...)` in
`kubejs/client_scripts/sighmonk_tooltips.js`, next to the Astral Satchel entry and
for the same reason: the pack already ships that file, and a key added there wins
over any mod language file. Only `en_us` is covered - a client in another language
still shows the raw key until the pack translates those languages too. Only the
display names are pack-owned; terrain, features and structures stay Incendium's.

## Apotheosis towers removed from worldgen

Apotheosis' four surface towers (`apotheosis:tower_main`, `tower_leaf`, `tower_sand`
and `tower_spruce`) hand out Apotheosis-tier loot from their own chests, away from the
pack's boss progression. The mod stays installed - affixes, gems, spawners and its
rarity balance (above) are untouched; only the four structure files are overridden, in
`sighmonk-structure-placement`, each a full copy with one line changed:

```json
"start_pool": "minecraft:empty"
```

`minecraft:empty` is vanilla's element-less pool, so `JigsawPlacement` returns no start
and nothing is placed - no tower, no `beard_thin` platform. The structures stay
registered under their ids, so the mod's own data (`#apotheosis:tower_*` biome tags,
template pools, loot tables, the mod's own advancement files) still loads
and `/place structure apotheosis:tower_main` still works for an admin who wants one.
The four files differ from the mod only in `start_pool`; `biomes`, `step`,
`terrain_adaptation`, `start_height`, `project_start_to_heightmap` and `size` are
copied verbatim.

The alternative was one override of the structure set `apotheosis:towers` with an
empty `structures` list. That set holds exactly these four towers and nothing else, so
it would have been equivalent in scope, but the empty start pool is the mechanism the
pack already uses for `createminiskyvillage` and `towerofochrum`, and a per-structure
file cannot silence anything the author did not intend to silence.

Verify in a fresh world with `/locate structure apotheosis:tower_main` (and the other
three ids): no result. Chunks generated before the change keep any tower they already
hold.

## The old ruin on the water edge

`create_structures_arise:createoldruine` is a six by six ruin (`ruinegp`, 6 x 6 x 5,
mossy cobblestone and zinc) that kept generating half on land and half over the water.
Its file in the mod is a plain surface jigsaw: `step: surface_structures`,
`terrain_adaptation: beard_thin`, `start_height: absolute 0`,
`project_start_to_heightmap: WORLD_SURFACE_WG`, `biomes: #structures_arise:landbiomes`,
owned alone by `create_structures_arise:createoldruine` (spacing 90, separation 15).

Two independent causes, and both had to go:

1. `WORLD_SURFACE_WG` is the topmost non-air block, so over water it reports the
   *water surface*. Where Tectonic drops a `plains`/`forest` chunk below sea level the
   chunk keeps its land biome, the heightmap still says "surface", and the ruin is
   planted at the waterline instead of on the seabed. This is the #228/#257 defect, so
   the override copies the file with `"project_start_to_heightmap": "OCEAN_FLOOR_WG"`,
   exactly like the four structures above.
2. The biome tag is wider than its name. `#structures_arise:landbiomes` lists the
   mod's land biomes and then `#minecraft:stronghold_biased_to`. Vanilla's list is land
   only, but Terralith and Regions Unexplored both append their whole overworld sets to
   that tag (`values` without `"replace": true`), which drags in
   `regions_unexplored:rocky_reef` and `hyacinth_deeps` (both in `#minecraft:is_ocean`
   through RU's own `is_ocean` tag), RU's `cold_river`/`muddy_river`/`tropical_river`
   (`#minecraft:is_river`), and the beaches - `regions_unexplored:grassy_beach`,
   `gravel_beach` and `terralith:gravel_beach`, all in `#minecraft:is_beach`. On a
   beach the heightmap fix does not help: the sand is the surface, and a ruin whose
   start lands a few blocks from the waterline hangs over the sea whatever height it is
   projected to.

The override keeps `start_pool`, `size`, `step`, `terrain_adaptation`, `start_height`
and `use_expansion_hack` verbatim and changes the two fields that cause the defect.
`biomes` becomes `#structures_arise:landbiomes` minus the three water tags, written
with the NeoForge biome operators Apotheosis' own structure files already use:

```json
"biomes": {
  "type": "neoforge:and",
  "values": [
    "#structures_arise:landbiomes",
    { "type": "neoforge:not", "value": "#minecraft:is_ocean" },
    { "type": "neoforge:not", "value": "#minecraft:is_river" },
    { "type": "neoforge:not", "value": "#minecraft:is_beach" }
  ]
}
```

Land placement is unchanged: every biome that already worked is still in the tag, and
`OCEAN_FLOOR_WG` equals `WORLD_SURFACE_WG` on a column without water.

What is left is the usual residual of a one-column heightmap: in a land chunk that
Tectonic drowned, the ruin now sits on the seabed with `beard_thin` blending the
terrain, which reads as a half-submerged ruin rather than a building on the water, and
a placement whose start point lands just above the waterline can still touch the sea at
its edge.

The other `create_structures_arise` structures still use `#structures_arise:landbiomes`
unnarrowed, so the reef, river and beach pollution of that tag applies to them too until
each one is reported and given the same treatment.

Verify on a fresh coastline world with `/locate structure
create_structures_arise:createoldruine`: it must not answer with a site whose biome is
`#minecraft:is_beach`, `#minecraft:is_river` or `#minecraft:is_ocean`, and an
`/execute if block` on the ruins that remain must find ground under the whole footprint.

## Regions Unexplored Nether biome frequency

Regions Unexplored 0.6.3 does not override the multi-noise preset and does not use
TerraBlender. `net.regions_unexplored.lithostitched.RULithostitched` registers
Lithostitched biome injectors and regions in code, and both the weight and the
`can_replace` target of every biome come from
`config/regions_unexplored/common.json` (`biome_placements`). Each of the four Nether
surface biomes owns one region, `regions_unexplored:<biome>`, that replaces exactly
one vanilla biome:

| RU biome | Replaces | Weight before | Share before | Weight after | Share after |
| --- | --- | --- | --- | --- | --- |
| `regions_unexplored:blackstone_basin` | `minecraft:crimson_forest` | 60 | 37.5% | 8 | 7.4% |
| `regions_unexplored:glistering_meadow` | `minecraft:soul_sand_valley` | 60 | 37.5% | 8 | 7.4% |
| `regions_unexplored:infernal_holt` | `minecraft:basalt_deltas` | 60 | 37.5% | 8 | 7.4% |
| `regions_unexplored:mycotoxic_undergrowth` | `minecraft:nether_wastes` | 60 | 37.5% | 8 | 7.4% |

The share is `weight / (weight + 100)` because Lithostitched ships the vanilla
`lithostitched:the_nether` region with weight 100 over `#minecraft:is_nether`, and a
region only competes for the biomes in its own `biomes` set. The real chunk
percentage depends on the cellular region noise and has to be sampled in game; the
table is the weight ratio the game rolls against.

The weights are lowered through a datapack, not the mod config:
`BiomeInjectorManager.applyBiomeInjectors` collects every datapack region first and
then skips a code-declared region whose id already exists (`containsKey` before
`put`). `config/paxi/datapacks/sighmonk-ru-nether-regions/` therefore ships
`data/regions_unexplored/lithostitched/region/<biome>.json` for the four biomes with
`weight: 8` and the original target biome, and Paxi loads it last. The mod config
keeps its 60s because they only feed the code region that the datapack now shadows.

Nothing is removed: the four biomes still generate, their structures and features
are untouched, and every block stays obtainable in survival - it just takes about
five times as much Nether travel to reach each biome. `regions_unexplored:inferno`
is an Overworld cave biome and `regions_unexplored:redstone_abyss` does not exist in
0.6.3, so neither is affected. The injectors are built when a level's biome source is
created, so existing chunks keep the biomes they were generated with and a world
restart (not `/reload`) is needed for the new weights to apply to new chunks.

