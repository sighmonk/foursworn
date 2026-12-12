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

## What Distant Horizons and Chunksmith hold

- Distant Horizons keeps LOD data for the world, not for the current render distance.
  `realTimeUpdateDistanceRadiusInChunks = 256` with generation requests out to 4096
  blocks is what makes flying reveal terrain ahead of the player.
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
the 2026-12-12 review; re-run it after a mod bump instead of reading the log from the
top.

| Line | What it means | Action |
| --- | --- | --- |
| `mixin: Reference map '*.refmap.json' ... could not be read` | Development-only refmaps are absent in a production jar. | Ignore. |
| `Sodium: Force-disabling mixin 'features.render.world.sky.*'` | Iris owns the sky and the fog while shaders are installed. | Ignore. |
| `mixin: Error loading class: me/jellysquid/mods/sodium/...` | A mod probes the old Sodium package names. | Ignore. |
| `eyeconfig: [validation] endrem:lost_eye` / `undead_eye: remove_defaults is on but no source was given` | Both eyes are granted as boss-kill rewards in `kubejs/server_scripts/sighmonk_bosses.js`, so `eyeconfig` does not need a loot source. | Ignore; do not remove the entry. |
| `irons_spells_js: Plugin ... EntityJSPlugin does not have required mod 'entityjs'` | Optional bridge for a mod the pack does not install. | Ignore. |
| `KubeJS Server: Failed to parse recipe 'create_ironworks:...'` and `cataclysm_spellbooks:...` | Third-party recipe JSON uses a pre-1.21 result shape or names items the pack does not have. Those recipes do not load. | Tracked in [#222](https://github.com/sighmonk/foursworn/issues/222). |
| `LootDataType: Couldn't parse element ... wares:chests/village/*_warehouse` | `ctov` ships stale compat loot tables for a mod the pack does not install; they use `minecraft:set_nbt`, which 1.21.1 removed. Nothing in game references them. | Ignore. |
| `lithostitched: Couldn't find template pool reference: minecraft:` | A structure ships a jigsaw with an empty pool reference, so that piece falls back. | Tracked in [#222](https://github.com/sighmonk/foursworn/issues/222). |
| `Chunksmith: worldgen fault diagnostic active` and `config/chunksmith/worldgen-faults.txt` | Chunksmith caught a vanilla worldgen error and kept it out of the server log. Faults are attributed per structure in the file. | Read the file and report the named datapack; `create_structures_arise:createmonsterroom` was the 2026-12-12 case. |
| `C2ME HookCompatibility: Certain optimizations may be disabled because ChunkDataEvent.Save is used by: architectury ...` | One Architectury mod listens to chunk saves, which costs a C2ME serialisation optimisation. | Ignore unless that mod is removed. |
| `C2ME` plus `ConcurrentModificationException` in `PersistentEntitySectionManager.updateChunkStatus` on world load | Vanilla iterates a chunk's entity list while something mutates it. The task fails, the game continues. | Tracked in [#221](https://github.com/sighmonk/foursworn/issues/221). |
| `GeckoLib: Unable to parse animation: idle` / `sit` / `attack` / `attack_single` / `supernova`, cause `Failed to parse expression '-'` | A mod ships an animation JSON GeckoLib rejects; the mob falls back to a static pose. The line does not name the mod. | Tracked in [#222](https://github.com/sighmonk/foursworn/issues/222); needs a bisect. |
| `ModFile/LOADING: Access transformer file META-INF/accesstransformer.cfg provided by mod pride does not exist!` | `pride` is `pridelib`, jar-in-jar inside `lambdynamiclights`; the AT entry in its metadata is stale. | Ignore. |
| `StreamsReflowing` `SR-D00xx` INFO lines and `icys-better-horses` `HORSE_NATURAL_SPAWN` lines | Both mods log every terrain plate and every naturally spawned horse at INFO. | Ignore; they only cost log size. |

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
5. Report a stutter with a profile: `/spark profiler start`, wait 30 s, `/spark profiler
   stop`. A stack from `latest.log` and the chunk counts alone do not show what a frame
   spends its time on.
6. Cap `maxFps` at the panel's refresh rate. `config/defaultoptions/options.txt` ships
   160 and a running instance keeps whatever its own `options.txt` says (the reviewed
   session had drifted to 120 with vsync off), so frames past the refresh rate are
   rendered for nothing but GPU time and heat.
