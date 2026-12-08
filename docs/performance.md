# Memory and performance notes

Foursworn runs a large world-generation stack, so memory is the resource that
runs out first. This page records what the pack ships, what the logs actually
mean, and which warnings are third-party noise.

## Budget

The Prism instance is configured with `-XX:+UseZGC -XX:+ZGenerational` and an 8 GB
maximum heap. ZGC needs headroom for concurrent collection, so the practical
limit is lower than 8 GB; a client that reads 90 % committed is already close to
thrashing.

## What Distant Horizons and Chunksmith hold

- Distant Horizons keeps LOD data for the world, not for the current render
  distance. `realTimeUpdateDistanceRadiusInChunks = 256` with generation requests
  out to 4096 blocks is what makes flying reveal terrain ahead of the player.
- Chunksmith writes an LOD store of its own. A flying session reported
  `14571 chunks, 80106363 bytes (5.4 KB/chunk)` in `latest.log`.
- Both are disk/CPU heavy on the first pass and cheap afterwards; the chunk
  counts in a log are not by themselves a leak.

## AllTheLeaks

`config/alltheleaks.json` raises a warning at
`memoryUsageWarningPercentage: 90` and keeps a candidate list for objects it
thinks should have been collected. A readout like

```text
B: 3934MB / C: 7392MB / Diff: +3458MB
ChunkAccess:
- LevelChunk (minecraft): 2882
```

means "the heap is 90 % committed and 2882 `LevelChunk` objects are still
reachable". The same session later reported `LevelChunk: 4332`, so collection is
happening. Treat the number as a prompt to lower render distance or close the
world, not as proof of a leak. Raise `memoryUsageWarningPercentage` only if you
want the warning gone.

## Known third-party exception

The same session logged a `ConcurrentModificationException` inside vanilla
`PersistentEntitySectionManager.updateChunkStatus`, immediately after
`cozys-improved-wolves` initialised legacy wolf data, followed by a ModernFix
watchdog dump for a 40 s tick. The game did not crash. The iteration belongs to
vanilla, so the trigger is a mod touching the entity list during a chunk status
update; nothing in `config/` or `kubejs/` is involved.

If it repeats, report it to the Cozy's Improved Wolves tracker with the stack from
`logs/latest.log` rather than changing performance mods blindly.

## Practical steps

1. Lower the render distance before a long flight; Distant Horizons still shows
   the far terrain.
2. Let a session finish its first LOD pass before judging memory.
3. Keep `alltheleaks` installed: without it these reports do not exist at all.
4. Do not stack a second chunk-cache or pregeneration mod on top of Chunksmith.
