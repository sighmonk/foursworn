# Memory and performance notes

Foursworn runs a large world-generation stack, so memory is the resource that runs
out first. This page records what the pack ships, what the logs actually mean, which
warnings are third-party noise, and what changed on the last log review.

## Budget

The Prism instance is configured with `-Xms512m -Xmx8096m` and no collector flag, so
the client runs the JDK 21 default, G1. An older revision of this page claimed
`-XX:+UseZGC -XX:+ZGenerational`; that was never true of a stock instance, because ZGC
has to be requested on the command line and nobody requested it.

G1 is the right pick at this size. The heap has to hold roughly 250 mods, and a
concurrent collector needs 1-2 GB of extra headroom for the same payload, which is the
memory a big world has no spare of. The pauses G1 produces at 8 GB are far below a
frame, so the trade costs nothing a player can feel.

That leaves the real limit below 8 GB: the heap is not the bottleneck, chunk generation
is. Raising the maximum past 10 GB does not make the first world load faster, it only
makes every collection longer. A client that reads 90 % committed is already close to
thrashing and wants a lower render distance, not a bigger heap.

## What a fresh world costs

Measured on 2026-12-12 with a 247-jar instance (Ryzen 7 7800X3D, 8 cores, 31 GB RAM,
`-Xmx8096m`), launching the client and creating an ordinary world:

| Stage | Time |
| --- | --- |
| Launch to `Setting user` | 13 s |
| `ModernFix reached bootstrap stage` | 10.6 s after launch |
| Resource reload finished (`Loaded 4520 advancements`) | 37 s after launch |
| `Preparing spawn area` | 3.98 s |
| World entry to a playable frame | a few seconds more, while chunks stream in |
| First Distant Horizons / Chunksmith LOD pass | minutes, once per world |

Two consequences:

- 37 s to the main menu is normal for this pack and is dominated by mod loading and the
  resource reload, not by the world.
- The first minutes in a **new** world are the expensive ones. Nothing is broken when
  the client hitches while `Preparing spawn area` and the LOD passes run; the second
  visit to the same area is cheap.

The session also logged `ModernFix: Configuring Minecraft's max.bg.threads option with 5
threads` on an 8-core CPU. ModernFix only fills that property in when it is missing, so
it can be overridden with `-Dmax.bg.threads=8` in the JVM arguments to parallelise the
resource reload further. That override is deliberately not shipped: it has not been
measured, and it only affects loading screens.

## Remove Reloading Screen and quick play

The pack ships Remove Reloading Screen (`rrls`) with its mod default
`hideOverlays = "ALL"` in the instance `config/rrls.toml` (the pack does not ship
that file, so every instance gets the default). With `ALL` or `LOADING` the mod
closes the loading overlay at the end of the client constructor and calls
`onResourceLoadFinished` there, so the title screen is up while mod loading and the
resource reload still run. That is why the title can appear well before ModernFix
prints `Game took ... seconds to start`.

The same early close breaks quick play (Prism `-w`, `--quickPlaySingleplayer`): the
world opens before NeoForge runs `InterModEnqueueEvent`, and a mod that registers
its server config in that event - here `irons_spells_js` registering
`irons_spellbooks-server.toml` - crashes the integrated server on world start with
`Cannot get config value before config is loaded`. Set
`hideOverlays = "RELOADING"` in `rrls.toml` to show the initial loading screen
(in-game reloads stay hidden); the world then starts after mod loading. The agent
instance gets that value from `agent-game.ps1 -World`, see
[tooling.md](tooling.md#agent-gameps1) and
[#545](https://github.com/sighmonk/foursworn/issues/545).

## What Distant Horizons and Chunksmith hold

The pack ships `rendererMode = "DISABLED"` in `config/DistantHorizons.toml`, so
Distant Horizons draws no LODs on a fresh install until the player turns on
**Enable Rendering**. The measurements below describe sessions with DH rendering
enabled.

- Distant Horizons keeps LOD data for the world, not for the current render distance.
  `realTimeUpdateDistanceRadiusInChunks = 256` with generation requests out to 4096
  blocks is what makes flying reveal terrain ahead of the player.
- The shipped client defaults are the DH quality preset `2. Low` and CPU load preset
  `2. Low Impact`: `lodChunkRenderDistanceRadius = 128`, `numberOfThreads = 2`
  (`ceil(8 * 0.25)` on this 8-logical-CPU machine) and `threadRunTimeRatio = 1.0`.
  DH cannot store the presets themselves, only the values they apply, so a CPU with
  more logical processors gets the same two threads rather than a scaled count.
- DH recommends a concurrent collector when it sees G1, and the pack suppresses that
  message in `config/DistantHorizons.toml`. The collector itself is unchanged: G1 at
  8 GB is the deliberate choice described [above](#budget). Moving to ZGC means
  editing the instance JVM arguments, not the pack.
- Chunksmith writes an LOD store of its own. A flying session reported
  `14571 chunks, 80106363 bytes (5.4 KB/chunk)` in `latest.log`.
- Both are disk/CPU heavy on the first pass and cheap afterwards; the chunk counts in a
  log are not by themselves a leak, and stacking a third LOD or pregeneration mod on top
  of them doubles the work for no visible gain.

## AllTheLeaks

`config/alltheleaks.json` raises a warning at `memoryUsageWarningPercentage: 90` and
keeps a candidate list for objects it thinks should have been collected. A readout like

```text
B: 3934MB / C: 7392MB / Diff: +3458MB
ChunkAccess:
- LevelChunk (minecraft): 2882
```

means "the heap is 90 % committed and 2882 `LevelChunk` objects are still reachable".
The same session later reported `LevelChunk: 4332`, so collection is happening. Treat
the number as a prompt to lower render distance or close the world, not as proof of a
leak. Raise `memoryUsageWarningPercentage` only if you want the warning gone.

## Known third-party noise

Most lines in a Foursworn log are not pack bugs. This table is the classification from
the 2026-12-27 review (the Prism client `latest.log` from 21:50-22:04 and the overworld
spark profile `e2WGF6wwQM`); re-run it after a mod bump instead of reading the log from
the top. The 2026-12-27 profile reported 20.001 TPS over its last minute (MSPT mean
28.17 ms, p95 46.48 ms); the log had no SeedGen, Continuity, `FinalizeSpawnEvent` or
Horde Nights errors. The reviewed Prism instance was behind the repository
(`sighmonk_core` 0.2.5 and 61 structure files missing), so its 9
`Tried to load invalid item: 'Item must not be minecraft:air'` errors came from that
stale install; the current pack's structure files carry no air stacks and a fresh agent
client logged 0. The session also exposed one remaining bundled pack path
(`container/(-trinkets)inventory.png`), removed from the compat zip in this cleanup;
the fresh client logs 0 `Invalid path in datapack` lines, and the 3 remaining
`Invalid path in pack` lines come from mod jars, not from pack files.

| Line | What it means | Action |
| --- | --- | --- |
| `mixin: Reference map '*.refmap.json' ... could not be read` | Development-only refmaps are absent in a production jar. | Ignore. |
| `Sodium: Force-disabling mixin 'features.render.world.sky.*'` | Iris owns the sky and the fog while shaders are installed. | Ignore. |
| `Sodium-VertexConsumerTracker: Class dev.emi.emi.screen.StackBatcher$UnlitFacade$Consumer does not support optimized vertex writing code paths` | EMI's recipe-viewer stack batcher does not implement Sodium's optimized vertex writer, so that screen gets the slower fallback; rendering still works and the warning is one line per launch (issue #518). | Ignore; known client noise between the pinned EMI and Sodium versions. |
| `mixin: Error loading class: me/jellysquid/mods/sodium/...` | A mod probes the old Sodium package names. | Ignore. |
| `eyeconfig: [validation] endrem:lost_eye` / `undead_eye: remove_defaults is on but no source was given` | Both eyes are granted as boss-kill rewards in `kubejs/server_scripts/sighmonk_bosses.js`, so `eyeconfig` does not need a loot source. | Ignore; do not remove the entry. |
| `irons_spells_js: Plugin ... EntityJSPlugin does not have required mod 'entityjs'` | Optional bridge for a mod the pack does not install. | Ignore. |
| `RecipeManager` / `KubeJS Server: Failed to parse recipe 'create_ironworks:...'` for `create:mixing`, `pressing`, `crushing`, `splashing` and `sequenced_assembly` | `Create: Ironworks 4.0.3` is still the newest NeoForge 1.21.1 build and still writes the 1.20 result shape `results: [{"item": {"id": ...}}]`; Create 6 rejects every such recipe, which dropped the brass, bronze, steel and tin chains. | Fixed in the pack: the same recipe ids are re-shipped with the 1.21 encoding under `kubejs/data/create_ironworks/recipe/` and `kubejs/data/create/recipe/`. See [the encoding note](#the-create-121-result-encoding). |
| `SimpleJsonResourceReloadListener: Couldn't parse data file create_ironworks:misc/compat/create_dd/recipe/crafting/tin_ingot_from_decompacting` (and `tin_nugget_from_decompacting`) | Create: Ironworks' Create: Dreams & Desires compat recipes have a trailing comma after the ingredient item; the malformed JSON is rejected before the `neoforge:mod_loaded` condition can hide it. The mod is not installed, so nothing uses those recipes. | Ignore; upstream JSON typo in Create: Ironworks 4.0.3 (2 ERROR in the 2026-12-27 log). |
| `RecipeManager` / `KubeJS Server: ...` `create_ironworks:misc/compat/better_smithing_upgrades/*` (8 smithing recipes) | The compat folder references `better_smithing_upgrades:basic_upgrade_smithing_template`, an item that does not exist because the mod is not installed, and the recipe carries no condition. | Ignore; it is the mod failing to gate a compat recipe, not a missing chain. |
| `RecipeManager` / `KubeJS Server: ...` `cataclysm_spellbooks:...` and `alshanex_familiars:...` | Both mods ship recipes for items they do not register (`cataclysm_spellbooks:murasama`, `excel_upgrade_mana`, ...) and a cauldron brew with an empty `fluid_stack[]` component. | Ignore; nothing in game references those recipes. |
| `RecipeManager` / `KubeJS Server: ...` `irons_spellbooks:alchemist_cauldron/...`, `minecraft:alchemist_cauldron/...` and `incendium:upgrade_elytra` | Iron's Spellbooks and Incendium ship alchemist-cauldron brews with an empty `fluid_stack[]` component and a smithing recipe with an empty template list; the recipe fails to parse and falls back to vanilla. | Ignore; nothing in the pack adds or reads those recipes. |
| `LootDataType: Couldn't parse element ... wares:chests/village/*_warehouse` | `ctov` ships stale compat loot tables for a mod the pack does not install; they use `minecraft:set_nbt`, which 1.21.1 removed. Nothing in game references them. | Ignore; 7 ERROR in the 2026-12-27 log. |
| `LootDataType: Couldn't parse element ... ecologics:blocks/pale_moss_layer` | Ecologics 2.3.12 ships a loot table for `ecologics:pale_moss_layer` that references the later `minecraft:pale_moss_block` and `minecraft:pale_moss_carpet` items/blocks, which do not exist in 1.21.1. | Ignore; 1 ERROR in the 2026-12-27 log and the unused table never loads. |
| `lithostitched: Couldn't find template pool reference: minecraft:` | A structure ships a jigsaw whose pool reference resolves to an empty path, so that piece falls back. No datapack JSON and no structure NBT in the instance carries an empty `pool`, so the jigsaw comes from mod code and cannot be attributed from the pack. | Ignore; the 2026-12-12 reports were single pieces at `-654, 19, 2009` and `87, 22, 1938`. |
| `TagLoader: Couldn't load tag relics:relics` / `simplytooltips:simply_swords_compat` (also repeated by KubeJS) | A tag lists entries that no installed mod registers, so the tag loads empty. Nothing reads those two tags. | Ignore. |
| `AbstractPackResources: Couldn't load fabric:overlays metadata` / `Unknown resource condition key: tectonic:config` | Tectonic 3.0.28 registers Fabric resource-condition overlays for its optional packs; on NeoForge 1.21.1 with Connector those condition keys are unknown and the metadata read fails, but Tectonic's data pack still loads automatically (`Found new data pack tectonic`). | Ignore; upstream Connector/Fabric-condition mismatch. |
| `fzzy_config: Mod terralith uses outdated modproperties format` | Terralith 2.6.2 ships the older Fzzy Config `modproperties` metadata shape; Fzzy ignores it and loads the remaining config defaults. | Ignore; upstream Terralith metadata. |
| `xaero.lib / xaero.map / xaero.hud: io exception while checking patreon / versions: Online mod data expired! Date: Sun Dec 20 10:35:27 CET 2026` | Xaero's bundled online mod data expired; the check is version/patreon metadata only, not map data. | Ignore; version check only. |
| `UniformHeight: Empty height range: [6 above bottom--1 absolute]` | A mod's worldgen height provider resolves to an empty range in this dimension height; the placement is skipped, no crash or chunk corruption. | Ignore; advisory worldgen noise (3 lines in the 2026-12-27 session). |
| `IronsLib: Failed to handle Data response: java.net.ConnectException` | Iron's Lib's Patreon/data HTTP request could not connect (offline or blocked network). | Ignore; telemetry-style lookup, no gameplay effect. |
| `paxi: Unable to find Paxi repository source when removing duplicates from available packs` | Paxi tries to clean duplicate pack entries from a source it did not create (the pack list comes through packwiz, not a Paxi repository); resource packs still load in order. | Ignore; 1 ERROR in the 2026-12-27 log, resource packs loaded normally in the fresh client session. |
| `SoundEngine: Unable to play empty soundEvent: minecraft:entity.<mob>.ambient` | A mob's ambient sound event id resolves to no sound in the active sound packs. | Ignore; harmless client audio warning. |
| `SpriteContents: Invalid frame index on sprite born_in_chaos_v1:dimanim` | Born in Chaos' animation metadata points at frame 1 of a one-frame sprite. | Ignore; visual fallback, 6 WARN in the 2026-12-27 log. |
| `mixinsquared-canceller: Cancelled mixin ...` (AsyncParticles conditional mixins) | AsyncParticles conditionally disables its own mixins when another mod's feature overlaps; MixinSquared reports each self-cancelled mixin. The mod logs `AsyncParticles will cancel some of its mixins ... so you can ignore the related Mixinsquared-canceller warnings below.` first. | Ignore; deliberate conditional mixin opt-out (18 WARN in the 2026-12-27 session and the 2026-12-28 world join). |
| `[EMI] <class> is tainted by ...` | EMI prints this generic warning when another mod mixins into one of its classes. Emiffect (`RecipeScreen`), Polymorph (`EmiRecipeFiller`) and Not Enough Recipe Book (`EmiScreenManager`, `EmiScreenManager$SidebarPanel`) trigger it; EMI still baked 48,065 recipes in 1,578 ms and reloaded its plugins after the warnings in the 2026-12-28 world join. | Ignore; the mixins belong to recipe-viewer addons the pack installs on purpose (#513). |
| `mixin: Error loading class: journeymap/client/event/handlers/HudOverlayHandler` | Gnetum 3.3.7 has an optional JourneyMap compat mixin, but JourneyMap is not installed; the class probe fails once at startup. | Ignore; optional compat probe (1 WARN per launch in the 2026-12-27 and 2026-12-28 logs). |
| `ItemStack: Tried to load invalid item: 'Item must not be minecraft:air'` | Structure NBT templates from third-party mods stored `minecraft:air` in item stacks, which 1.21.1 rejects while loading the template. | Fixed in the pack: `sighmonk-structure-placement` cleans stale `minecraft:air` stacks from 64 third-party structure templates (#534/#561). The 2026-12-27 Prism log still had 9 lines because that instance had not synced the repo; current agent runs log 0. |
| `BiomeWrapper_neoforge: unable to serialize: net.minecraft.world.level.biome.Biome@...` | Distant Horizons 3.3.3 logged a WARN for every biome wrapper while generating LODs; one session reached ~265k lines. DH stays on 3.3.3 for SeedGen compatibility and the shipped config sets `globalFileMaxLevel = "ERROR"` and disables the world-gen/renderer/network file categories. | Fixed in the pack: the 2026-12-15 session (DH 3.3.3, shipped config) logged 0 lines. Re-enable a category in `config/DistantHorizons.toml` only while debugging DH. |
| `EventBus: Exception caught during firing event: null` / `Cannot invoke "java.util.List.iterator()" because ... EntityGetter.players() is null` on `FinalizeSpawnEvent` from a DH world-gen thread | SeedGen's `TreeGrower`/`ModStructures` builds structures in a stand-in world whose `players()` is null; Apotheosis (`ApothMobEvents.finalizeMobSpawns`, identical in 8.9.0 and 8.9.1) calls `getNearestPlayer` there and throws. | Fixed in the pack: `config/seedgen.json` keeps `"structures": false` when SeedGen is enabled, and ships `"enabled": false` because the shipped Distant Horizons config has rendering off. Turn DH and SeedGen on together, never with structures true. |
| `ChunkAccess: Trying to mark a block for PostProcessing @ MutableBlockPos{...}, but this operation is not supported` | SeedGen paints mod feature blocks (leaves, kelp and similar) into its stand-in world; `ChunkAccess.markPosForPostprocessing` warns for each one. The 2026-12-27 session logged 4,280 lines at world start plus about 66k during play (70,518 WARN total), and SeedGen's stand-in bind held the server thread for 31.6 s at world start (`Seed Renderer is now generating LODs ... bound in 31626 ms`). | Fixed in the pack: `config/seedgen.json` defaults `"enabled": false`, matching the shipped `config/DistantHorizons.toml` (`rendererMode = "DISABLED"`, `enableRendering = false`). With SeedGen off the stand-in world is not created; enable it only together with DH. |
| `AttributeMap: Ignoring unknown attribute 'forge:step_height_addition'` / `'forge:entity_gravity'` | Apothic Attributes 2.11.0 still applies the old Forge attribute ids on NeoForge 1.21.1, so vanilla drops those two modifiers. | [Upstream issue 116](https://github.com/Shadows-of-Fire/Apothic-Attributes/issues/116); harmless to gameplay, no log filter is shipped. |
| `Chunksmith: worldgen fault diagnostic active` and `config/chunksmith/worldgen-faults.txt` | Chunksmith caught a vanilla worldgen error and kept it out of the server log. Faults are attributed per structure in the file. | Read the file and report the named datapack; `create_structures_arise:createmonsterroom`, then `pillagersteampunkairship` and `pillager_boat`, were the 2026-12-12/14 cases. The two pillager structures are now disabled by the structure-placement datapack. `create_structures_arise:deadlordshouse` (2026-12-28) was a template item frame with a stale Tile anchor; the frame is dropped in the `dead_lords_house1` override (#569). |
| `C2ME HookCompatibility: Certain optimizations may be disabled because ChunkDataEvent.Save is used by: architectury ...` | One Architectury mod listens to chunk saves, which costs a C2ME serialisation optimisation. | Ignore unless that mod is removed. |
| `ConcurrentModificationException` in `PersistentEntitySectionManager.updateChunkStatus` on world load | Cozy's Improved Wolves 2.3 and Improved Cats 2.3 replace a vanilla animal from `ServerLevel$EntityCallbacks.onTrackingStart` (`remove` + `addFreshEntity`), mutating the section's entity list while `updateChunkStatus` iterates it. The task aborts and the rest of that chunk's entities stay untracked (invisible spawn mobs until relog); C2ME's `rewrites-chunk-system` only opens the timing window. | Fixed in the pack: both Cozy mods were removed in #530 ([below](#entity-tracking-and-invisible-spawn-mobs)). |
| `GeckoLib: Unable to parse animation: idle` / `sit` / `attack` / `attack_single` / `supernova` | Three mods ship animation JSON GeckoLib rejects; the affected mobs fall back to a static pose. | Ignore; owners are named [below](#animation-files-geckolib-rejects). |
| `Failed to load function h-nigh:ref/tick/events/blood_moon/horde_mobs/zombies` or `.../bunk_blood_moon/.../zombies` | Horde Nights 1.3.15 has a selector typo (`@e[...],tag=!h-nigh.regened` instead of the second `tag` inside the brackets) on line 16 / line 14. | Fixed in the pack: full corrected function overrides live in `config/paxi/datapacks/sighmonk-tick-guards/`. |
| `Couldn't load advancements: [h-nigh:...]` | Seven Horde Nights advancements inherit optional parents from Re-Fished (`fish-oh:...`) or Blaze and Cave (`blazeandcave:...`), which the pack does not install; the missing parent advances fail to load. | Ignore; the Horde Nights changelog says the Re-Fished case logs a harmless console error. |
| `ModFile/LOADING: Access transformer file META-INF/accesstransformer.cfg provided by mod pride does not exist!` | `pride` is `pridelib`, jar-in-jar inside `lambdynamiclights`; the AT entry in its metadata is stale. | Ignore. |
| `StreamsReflowing` `SR-D00xx` INFO lines and `icys-better-horses` `HORSE_NATURAL_SPAWN` lines | Both mods log every terrain plate and every naturally spawned horse at INFO. | Ignore; they only cost log size. |
| `FilePackResources: Invalid path in datapack: ... ignoring` | Minecraft rejects resource paths containing spaces or other characters outside `[a-z0-9/._-]`. The bundled zips carried unreachable backups under `assets/`: Stay True's `old iron`, `cool netherrite`, `netherite no gold` and alternate colormap folders, Colourful Containers Dark's OptiGUI `OLD VILLAGERS` folder, two compat textures, and Colourful Containers Dark Compat's `container/(-trinkets)inventory.png`. | Fixed in the pack: the 2026-12-27 session still logged 2 lines for `(-trinkets)inventory.png`; that last dead entry was removed from the compat zip, so the next launch expects 0 `Invalid path in datapack` lines from bundled packs. |
| `BlockStateModelLoader: ... cut_sandstone.json / cut_red_sandstone.json ... Unknown blockstate property: 'axis'` | Stay True and Stay True Compats shipped old pillar blockstates for blocks that have no `axis` property on 1.21.1. | Fixed in the pack: both blockstates were removed in #538; the vanilla blockstates now select Stay True's models. |
| `ModelBakery: Unable to load model: 'farmersdelight:block/tomatoes_vine_stage*'` | Stay True Compats's Farmer's Delight tomato blockstate still referenced the pre-1.21 `tomatoes_vine_stage*` models for `ropelogged=true`. | Fixed in the pack: repointed to Farmer's Delight 1.3.4's `tomatoes_old_stage*` in #538. |
| `Failed to load model minecraft:models/block/bvb_template_sign_rot_0.json` / `rot_3` / `wall_sign` | BetterVanillaBuilding beta5's sign templates were exported in Blockbench's newer format (`angle: 1.0E-4`, `{x,y,z}` rotation instead of `axis`/`angle`, and a -67.5 degree rotation); 1.21.1 accepts only -45/-22.5/0/22.5/45 with `axis`. 1.21.1 signs render through the vanilla block entity renderer and do not use these models. | Ignore; upstream pack file, harmless to 1.21.1 signs. |
| `SingleFile: Missing sprite: watut:textures/particles/...` | Zombie Awareness 1.13.2 ships `assets/minecraft/atlases/particles.json` entries for optional WATUT particles, but WATUT is not installed. | Ignore; optional compat sprites. |
| `BlockStateModelLoader: nomansland:... / bountifulfares:...` and `ModelBakery: caverns_and_chasms:block/template_ingot_*` | Subterrous 1.0.0 bundles legacy/compat assets under namespaces of mods the pack does not install (Nomansland, Bountiful Fares, Caverns and Chasms), with blockstates/models that do not match 1.21.1. | Ignore; no installed block uses those models. |
| `Invalid path in pack: alexsmobs:book/.../devil's_hole_pupfish.txt` / `icys-better-horses:textures/gui/gui refs.zip` | Two mod jars ship resource paths that contain an apostrophe or space, which Minecraft rejects. The 2026-12-27 session logged 3 lines (2 for the horses zip, 1 for the Alex's Mobs book). | Ignore; jar contents, not pack files. |

## Known client crashes

### Ladder render crash: Eye Config + Not Enough Animations

The repeatable `Rendering entity in world` crash is:

```text
java.lang.IllegalStateException: Cannot get config value before config is loaded.
  at ... ModConfigSpec$ConfigValue.getRaw
  at ... CommonHooks.isLivingOnLadder
  at ... LivingEntity.onClimbable
  at ... notenoughanimations ... LadderAnimation.isValid
  ... eyeconfig.mixins.json:CommonHooksMixin ...
```

`Not Enough Animations` calls `onClimbable` while rendering another player on a ladder,
and `EndRemastered Eye Config`'s `CommonHooksMixin` reads its own config during that
render-thread call, before the config is loaded. It is a mod-pair bug, not a pack
setting.

The pack keeps `Not Enough Animations` and `eyeconfig`; removing `eyeconfig` would put
all sixteen eyes back into default loot. If a client hits the crash repeatedly, remove
`notenoughanimations-neoforge-*.jar` from that instance as a local workaround and report
the stack; a fresh launch also clears the broken session.

### Alex's Caves lightmap crash after another crash

`ACLightmapAdditions.ambientBonus` dereferences `Minecraft.getInstance().player` while
the client is recovering from a mod-loading or render failure. Alex's Caves Continued
1.1.3 is the newest 1.21.1 build, so this is downstream of the first crash (in the
reviewed logs, `eyeconfig` and the stale Regions Unexplored config). Fix or avoid the
first crash rather than reporting this one alone.

## Locating a tick-lag source

`Can't keep up!` with multi-second stalls needs a profile, not more log reading. In the
2026-12-12 and 2026-12-13 sessions the biggest stalls landed at world entry (view
distance change, `Chunksmith: LOD store enabled`) and alongside Chunksmith in-band LOD
fetch/inject and chunk generation: 34.9 s, 23.6 s, 15.4 s and 14.2 s in the reviewed
logs.

The 2026-12-16 profile ([spark.lucko.me/z6XtcXqPdU](https://spark.lucko.me/z6XtcXqPdU),
`/spark profiler --timeout 120`, 120 s, 2116 ticks instead of 2400, about 17.6 TPS) has
no single busy loop. Shares of the Server thread samples:

| Hotspot | Share | Detail |
| --- | --- | --- |
| Entity ticking (`EntityTickList.forEach`) | 33 % | vanilla villagers alone are 6.2 % (`Villager.customServerAiStep` -> `Brain.tick`, mostly `startEachNonRunningBehavior`) |
| Chunksmith LOD extraction on chunk save/unload (`CsLodExtractor.extractSection`) | ~10 % | mostly `BlockStateParser.serialize` (5.4 %) and `CsLodExtractor$Palette.id` (2.2 %); runs inside `ChunkMap.save` and `ExploredLodGuard.onUnload` |
| Chunk mob spawning (`NaturalSpawner.spawnForChunk`) | 4.7 % | vanilla, scales with loaded chunks |
| Datapack tick functions (`ServerFunctionManager.executeTagFunctions`) | 4.0 % | dominated by `endfight:tick` entity-selector scans (`@e[...]`, `scoreboard players reset`, `stopsound`) |
| Idle between ticks (`waitUntilNextTick`) | 28 % | not a hotspot |

The largest pack-side cost is Chunksmith converting saved and unloaded chunk sections to
LOD data on the Server thread; `lodFromExploredChunks` in `config/chunksmith/config.json`
is the switch for that extraction. Villager AI and chunk spawning are vanilla costs that
scale with the loaded village and chunk count.

The 2026-12-19 profile ([spark.lucko.me/U31F36Jgur](https://spark.lucko.me/U31F36Jgur),
120 s while flying in spectator over new Overworld chunks) has 1882 ticks, about 15.7 TPS
across the capture, median MSPT 11.6-13.2 ms, a 959 ms maximum and `Can't keep up!
Running 18008ms or 360 ticks behind` in the log. Server-thread shares:

| Hotspot | Share | Detail |
| --- | --- | --- |
| Entity ticking (`EntityTickList.forEach`) | 20.7 % | vanilla AI, movement and Alex's Mobs (seal and seagull ticks in the new ocean chunks); `LookControl` is only 0.14 s |
| Blocking chunk loads on player movement (`getChunkBlocking`) | 17.7 % | two `ServerboundMovePlayerPacket` moves waiting on chunk generation, almost all in the 60 s middle window |
| Chunksmith explored-LOD extraction (`CsLodExtractor.extractSection`) | 16.9 % | 12.74 s from `onSave` and 7.59 s from `onUnload`; 88 % of chunk-save time |
| Datapack tick functions (`executeTagFunctions` and scheduled `TimerQueue`) | 7.3 % | EDF Remastered `endfight:tick` and Darceno's Minecarts `vanillapluscarts:tick` scanning every tick while idle |
| `ServerChunkCache.tick` | 5.1 % | spawning and chunk ticking |
| Scheduled block and fluid ticks | 3.8 % | fresh terrain: FallingBlock, MossableBlock, leaves and flowing fluid |
| Custom `sighmonk-*` tick listeners (`DragonRitual.poll`, `SpellTargetIndicator`) | 3.7 % | blocking End and chunk loads while the player was in the Overworld; tracked in [sighmonk-mods#221](https://github.com/sighmonk/sighmonk-mods/issues/221) |

The pack side changes from this profile are `lodFromExploredChunks = false` in
`config/chunksmith/config.json` (see [config.md](config.md#chunksmith)) and the
`sighmonk-tick-guards` Paxi datapack, which skips the `endfight:tick` and
`vanillapluscarts:tick` bodies while no dragon, miniboss or minecart exists (see
[config.md](config.md#idle-datapack-ticks)). The remaining chunk-load spike is
exploration cost: spectator flight over new terrain outruns chunk generation.

Start the capture **before** the lag and let spark stop and upload it:

```text
/spark profiler --timeout 120
```

Reproduce the stall, then paste the `https://spark.lucko.me/...` link into the issue.
A profiler left running for 20 minutes with no reproduction produced no useful profile
in the 0.4.0 session; `/spark profiler stop` without a link is equally useless. On a
dedicated server use `/spark profiler --timeout 120 --save-to-file` and attach the file.

## Animation files GeckoLib rejects

`GeckoLib: Unable to parse animation: <name>` does not name a file, but the STDERR copy of
the exception carries the expression that failed, and that is enough to find the owner:
grep the jars for the expression, then read the animation names of the file that contains
it. The 2026-12-12 session logged seven failures, fourteen lines, because GeckoLib prints
the ERROR and its `LoggedPrintStream` echo:

| Animation | Value GeckoLib cannot parse | Owner |
| --- | --- | --- |
| `idle` ×3, `attack` | `"vector": [0, "-", 0]` — a `-` placeholder where a number or Molang expression belongs | `born_in_chaos_v1` 1.7.6: `babyskeleton`, `babyskeletondeamon`, `boneimp` (`idle`), `scarletpersecutor` (`attack`) |
| `sit` | `easeinoutsine` written where an expression belongs | `crittersandcompanions` 2.7.0: `baby_snail.animation.json` |
| `supernova` | `nan-(math.sin(query.anim_time*2800)*3)` | `mowziesmobs` 1.8.2: `umvuthi.animation.json` |
| `attack_single` | `27.5+math.cos((query.anim_time-0.5)*180)*-4-nan` | `mowziesmobs` 1.8.2: `elokosa.animation.json` |

All three are all-rights-reserved, so the pack cannot ship corrected copies of their
animation files; the entries stay until the mods fix them. To re-check after a bump, run
`Select-String -Path logs/latest.log -Pattern 'Unable to parse animation' -Context 0,2`.

## The Create 1.21 result encoding

Create 6 changed how a processing output is serialised. The 1.20 form

```json
"results": [{ "item": { "id": "create:brass_ingot" } }]
```

fails with `No key id in MapLike[{"item":{"id":"..."}}]`; 1.21 wants

```json
"results": [{ "id": "create:brass_ingot", "count": 2, "chance": 0.5 }]
```

and `"processing_time"` rather than `"processingTime"`. `sequenced_assembly` uses the same
encoding for `results` and `transitional_item`. A recipe that repairs a mod's data goes in
`kubejs/data/<namespace>/recipe/...` under the same id and path as the file being replaced;
the KubeJS data pack wins over the mod jar.

## Entity tracking and invisible spawn mobs

World load could log a fatal task error, and new chunks could log it again:

```text
[Server thread/ERROR] [net.minecraft.util.thread.BlockableEventLoop/FATAL]: Error executing task on Chunk source main thread executor for minecraft:overworld
java.util.ConcurrentModificationException: null
  at java.util.ArrayList$Itr.checkForComodification
  at net.minecraft.world.level.entity.PersistentEntitySectionManager.lambda$updateChunkStatus$6
  at net.minecraft.world.level.entity.PersistentEntitySectionManager.updateChunkStatus
  at net.minecraft.server.level.ChunkMap.onFullChunkStatusChange
  at com.ishland.c2me.rewrites.chunksystem.common.TheChunkSystem.lambda$onItemUpgrade$0
  at net.minecraft.util.thread.BlockableEventLoop.doRunTask
  ...
  at net.minecraft.server.MinecraftServer.prepareLevels
```

The failing frame is vanilla. `updateChunkStatus` walks every entity section of the
chunk and runs `startTracking` over `EntitySection.getEntities()`, a plain `ArrayList`
inside `ClassInstanceMultiMap` with no lock. `startTracking` calls
`ServerLevel$EntityCallbacks.onTrackingStart` for each entity. Two mods hooked that
callback and replaced the entity:

- `cozys-improved-wolves` 2.3 `NativeWolfTrackingMixin` + `WolfReplacementHandler`
- `cozys-improved-cats` 2.3 `NativeCatTrackingMixin` + `CatReplacementHandler`

On `onTrackingStart` the handlers call `remove(...)` for the vanilla wolf or cat and
`ServerLevel.addFreshEntity(...)` for their replacement at the same position. Both
mutate the list being iterated, so the next `ArrayList$Itr.next()` throws. The chunk
task aborts mid-sections; the remaining entities of that chunk never finish
`startTracking`, so they stay invisible to the client until a relog retries tracking
without the vanilla animal. That is the invisible spawn villagers and wolves reported
on 2026-12-27 (#530).

The stack pointed at C2ME because `TheChunkSystem.onItemUpgrade` posts
`ChunkMap.onFullChunkStatusChange` to the chunk-source main thread at world load, when
the spawn chunks' animals are already in their sections. The 2026-12-12 bisect
(`-Xmx6G`, fixed seed, fresh worlds, 214 server-side jars) measured the timing:

| Jar set | Runs | `ConcurrentModificationException` |
| --- | --- | --- |
| C2ME 0.4.0-alpha.0.124 | 3 | 3 |
| C2ME removed | 1 | 0 |
| C2ME without `META-INF/jars/c2me-neoforge-rewrites-chunk-system-*.jar` | 2 | 0 |
| C2ME without `notickvd` only | 1 | 1 |

That is why removing the C2ME module hid the exception: vanilla delivers the status
change at another time. The mod-side cause is confirmed by the logs: 4 of 5 exceptions
in `2026-12-26-1.log.gz` are logged 1 ms after
`cozys-improved-wolves: Initializing legacy wolf data for <uuid>`, and
`2026-12-25-3.log.gz` logs it 8 ms after the same line. The 2.3 jars (and Cozy's
Improved Wolves 2.4.0, checked 2026-12-27) always replace from the tracking callback
(the mixins target `ServerLevel$EntityCallbacks.onTrackingStart`), and neither mod
offers a config switch. Both mods were removed from the pack in #530 so C2ME stays
installed; do not re-add them until upstream moves replacement out of the tracking
callback. The earlier C2ME bisect is
[#221](https://github.com/sighmonk/foursworn/issues/221).

## Reading a log without reading everything

`latest.log` is long and most of it is the noise above. Two filters get to what matters:

```powershell
Select-String -Path logs/latest.log -Pattern '/(ERROR|FATAL)\]'
Select-String -Path logs/latest.log -Pattern '/WARN\]' | Where-Object { $_.Line -notmatch '\[mixin/' }
```

```bash
grep -E '/(ERROR|FATAL)\]' logs/latest.log
grep '/WARN]' logs/latest.log | grep -v '\[mixin/'
```

A crash is a `crash-reports/*.txt` file; `latest.log` alone tells you which task failed,
not whether the game stopped.

## Practical steps

1. Lower the render distance before a long flight; Distant Horizons still shows the
   far terrain.
2. Let a session finish its first LOD pass before judging memory.
3. Keep `alltheleaks` installed: without it these reports do not exist at all.
4. Do not stack a second chunk-cache or pregeneration mod on top of Chunksmith.
5. Report a stutter with a profile: `/spark profiler --timeout 120` started before the
   lag, then paste the uploaded link. A stack from `latest.log` and the chunk counts
   alone do not show what a frame spends its time on.
6. Cap `maxFps` at the panel's refresh rate. `config/defaultoptions/options.txt` ships
   160 and a running instance keeps whatever its own `options.txt` says (the reviewed
   session had drifted to 120 with vsync off), so frames past the refresh rate are
   rendered for nothing but GPU time and heat.
