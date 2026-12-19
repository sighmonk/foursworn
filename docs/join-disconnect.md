# Connection lost on world join

A player joins a world and is immediately kicked with

```text
Internal Exception: io.netty.handler.codec.DecoderException:
Packet play/clientbound/minecraft:custom_payload (ClientboundCustomPayloadPacket)
was larger than I expected, found N bytes extra
```

This page starts with the procedure, then records the investigations, so the next
occurrence takes minutes instead of an evening.

## Runbook: it happened again

Stop at the first step that explains the error.

0. **If the log has `registryAccessSupplier is null` instead of a byte count**, this is
   the dedicated-server Heracles startup bug, not the decoder-skip bug below. Jump to
   [Dedicated server: registry access is null](#dedicated-server-registry-access-is-null)
   and check that both sides have the patched Heracles jar.
1. **Note the byte count.** `found 78 bytes extra` separates a known cause from a new
   one. Known so far: 71 and 78 both came from Heracles quest sync, fixed in
   `sighmonk_core` 0.2.4.
2. **Check the instance actually has the fixed mod.** `Get-ChildItem
   <instance>\minecraft\mods -Filter 'sighmonk_core*'` must show 0.2.4 or newer. A stale
   install, not a missing fix, is the most common reason a join still fails.
3. **Name the payload instead of guessing:**

   ```powershell
   .\scripts\payload-probe.ps1 -Install
   ```

   Launch with the Play button, join any world, then read `logs/latest.log`. The
   `P8OUT` line with a non-zero value just before `Exception caught in connection` is
   the culprit.

4. **Read that packet's `decode`** (`javap -p -c -cp <extracted jar> <class>`). Look for a
   buffer read inside `Optional.ifPresent`, a conditional, or a callback: any read that
   can be skipped leaves exactly the reported number of bytes behind.
5. **Fix the decoder, not the sender.** The sender bakes the length into the packet, so
   only a decoder-side mixin is durable. `sighmonk_core`'s `HeraclesQuestProgressMixin`
   is the shape to copy: `@Redirect` the `Optional.ifPresent` and consume the data on the
   empty path.
6. **Detach and clean up:** `.\scripts\payload-probe.ps1 -Remove`, then confirm
   `JvmArgs=`, `JoinWorldOnLaunch=` and `WrapperCommand=` are empty in `instance.cfg`.

## What the error means

NeoForge wraps every custom payload in `ClientboundCustomPayloadPacket`. Its
`decode` reads a payload id, looks the id up in the registry and delegates to that
payload's `StreamCodec`. If the delegate reads fewer bytes than the packet holds,
the leftover trips the length assertion and the connection dies. **The mod that
sends the payload is not always visible in the exception** - only the byte count
is, and it is stable for a given payload.

`ClientboundCustomPayloadPacket` is also how `SyncQuests`-style mod packets travel,
so this error can be a quest, config-sync or skill-sync packet, not a "custom"
payload in the everyday sense.

## Root cause found on 2026-12-11

71 bytes extra, on every join, on every world:

- `PinnedQuestHandler` (Heracles / Odyssey Quests 2.0.3) keeps the pinned quests
  per player in `data/heracles_pinned_quests.dat`.
- `earth.terrarium.heracles.mixins.common.PlayerListMixin` calls
  `QuestSyncer.sync(player)` when a player joins, which sends `SyncQuestsPacket`
  and immediately `SyncPinnedQuestsPacket` **in the same batch**.
- The client decodes both packets before it runs the `SyncQuests` handler, so
  `ClientQuests.get(id)` is still empty for the pinned quest, and the decoder skips
  the progress NBT:

  ```java
  // SyncPinnedQuestsPacket$Type#decode
  int size = buf.readVarInt();
  for (int i = 0; i < size; i++) {
      String id = buf.readUtf();
      ClientQuests.get(id).ifPresent(entry -> {
          CompoundTag tag = buf.readNbt();   // not executed when the quest is unknown
          map.put(id, new Progress(entry.value(), tag));
      });
  }
  ```

  The NBT stays in the buffer, the length check fails, the player is kicked.

So **any pin that exists in saved data at login makes the world unjoinable**, and
the pack created that state itself: [sighmonk_quest_hud.js](../kubejs/server_scripts/sighmonk_quest_hud.js)
pinned a quest inside `PlayerEvents.loggedIn` (before the client had the quest
list) and the pin was persisted between sessions.

## The fix that works

The decoder is patched in `sighmonk_core` (`HeraclesQuestProgressMixin` and
`HeraclesPinnedQuestsMixin`, both a `@Redirect` on the `Optional.ifPresent` call).
The redirect reads the progress NBT whether or not the quest is known, so an unknown
quest costs zero leftover bytes and the length assert can never trip. `defaultRequire`
stays `0`, so a Heracles update that reshapes the method drops the redirect instead of
failing to launch.

The pack keeps two secondary guards in `sighmonk_quest_hud.js`, which are hygiene now
that a pin cannot disconnect anybody:

- `clearPin(server, player)` empties the player's pin through the public API -
  `PinnedQuestHandler.getPinned(player).clear()` - then persists it with
  `PinnedQuestHandler.read(server).setDirty()`. It runs on login and logout.
- The auto-pin waits `JOIN_GRACE_TICKS` (100 ticks), so `SyncQuests` has already been
  applied when the first pin is written.

### Why clearing pins was never the real fix

Clearing only on login and logout repairs the saved data but not the join. Both hooks
sit on the same event as Heracles' own sync and Heracles' listener runs first, so the
clear happens **after** the packet was written. Confirmed on 2026-12-13:
`saves/New World (6)/data/heracles_pinned_quests.dat` was empty right after the
disconnect and the 78-byte failure came back on every world.

A `ServerEvents.loaded` sweep that deletes the saved file looks like it fixes the
ordering, but on 2026-12-14 a brand-new world still disconnected with an **empty** pin
file, which proved pins were only ever half of the story.

### What the 2026-12-14 probe showed

The same `-javaagent` probe, extended to print the payload id, named the real second
sender:

```text
P8IN  heracles:main/v1/heracles/sync_pinned_quests
P8OUT 0
P8IN  heracles:main/v1/heracles/sync_quest_progress
P8OUT 78
```

`SyncQuestProgressPacket` is sent in the join batch too, has the identical
`Optional.ifPresent(readNbt)` shape, and leaves the 78 bytes. Any pack-side fix would
have to stop Heracles from syncing progress at join, which the mod does not expose, so
the patch has to live in the decoder.



## Dedicated server: registry access is null

Seen on 2026-12-16 on a remote dedicated server. The dedicated server works and
singleplayer works, but every player is disconnected during quest sync:

```text
Failed decoding custom payload heracles:main/v1/heracles/sync_quests:
java.lang.NullPointerException: Cannot invoke "java.util.function.Supplier.get()"
because "earth.terrarium.heracles.Heracles.registryAccessSupplier" is null
```

The client stack trace names `Heracles.getRegistryAccess`, `SyncQuestsPacket$Type.decode`
and `CustomPacketPayload$1.decode`. It is **not** the `bytes extra` decoder shape:
the byte stream is consumed correctly, the packet decoder crashes before it can
return.

Root cause, tracked upstream as
[terrarium-earth/Heracles#292](https://github.com/terrarium-earth/Heracles/issues/292):

- `Heracles.setRegistryAccess(...)` is called only from the server starting event.
- Heracles 2.0.3 contains `HeraclesClient.init()`, which installs the client
  supplier backed by `Minecraft.getInstance().getConnection().registryAccess()`,
  but `HeraclesNeoForgeClient.onClientSetup` never calls it.
- Singleplayer hides the bug because the integrated server runs in the same
  process and its server-side call sets the static supplier for both sides.
- On a dedicated server the client supplier stays null and the first
  `sync_quests` packet fails to decode.

Upstream fixed this in
[commit `0f71ee80`](https://github.com/terrarium-earth/Heracles/commit/0f71ee807a8e6fd1189a90085b0ff13995dc99bb)
(`Add calls to HeraclesClient.init()...`). There is no Modrinth release newer
than 2.0.3 with that commit, so the pack pins a patched build of that commit as
`heracles-neoforge-1.21.1-2.0.3.jar` for both the client and the server.

To check an instance or server:

```powershell
Get-ChildItem <instance-or-server>\mods -Filter 'heracles-neoforge-1.21.1-2.0.3.jar' |
    Get-FileHash -Algorithm SHA256
```

The hash must match `mods/odyssey-quests.pw.toml` in the pack. If an older
Heracles jar is still present next to it, remove the old jar: two versions of
the same mod fail to load. Then restart the server and reconnect the client.

## Verifying a fix

The regression test is a join, because the progress packet is sent on every
join:

1. Singleplayer: `.\scripts\sync-instance.ps1`, launch, join a new world.
2. Dedicated server: install the server `.mrpack`, start the server, join with
   the client `.mrpack` (do this at least once for any `join-disconnect` fix).
3. In `logs/latest.log` there must be no `bytes extra`, no
   `registryAccessSupplier`, no `DecoderException` and no
   `Client disconnected with reason`.
4. To confirm the patch is live rather than the symptom being absent by luck, run the
   probe below: every `P8OUT` must print `0`.

If a join still fails, delete the stale save data and retry - it is only a list of ids:

```powershell
$saves = "$env:APPDATA\PrismLauncher\instances\Sighmonk Modpack 1.21.1\minecraft\saves"
Get-ChildItem $saves -Directory | ForEach-Object {
    Remove-Item (Join-Path $_.FullName 'data\heracles_pinned_quests.dat') -ErrorAction SilentlyContinue
}
```



## Payload probe: naming the real culprit

The exception does not name the payload. The probe does. It is a `-javaagent` that
rewrites `CustomPacketPayload$1#decode` and prints, for every payload the client decodes:

```text
P8IN  <payload id, first 48 bytes decoded as UTF-8>
P8OUT <bytes still unread when the codec returned>
```

The `P8OUT` line with a non-zero value immediately before `Exception caught in
connection` names the offender. On 2026-12-14 that was
`heracles:main/v1/heracles/sync_quest_progress` with `78` left after a `0` for
`sync_pinned_quests`, which is what ruled the pinned list out.

`scripts/payload-probe.ps1` builds it and attaches it:

```powershell
.\scripts\payload-probe.ps1 -Install   # build and set JvmArgs on the instance
.\scripts\payload-probe.ps1            # build only, prints the jar path
.\scripts\payload-probe.ps1 -Remove    # reset JvmArgs
```

Three details decide between a working probe and an evening lost to silence, and the
script handles all three:

- The agent must be compiled for Java 21 (`--release 21`). A jar built for Java 25 is
  class version 69, the game runs 65, and `-javaagent` fails before `premain` with no
  message in any log.
- Injected code may only call JDK classes (`System.err`, `StringBuilder`,
  `ByteBuf.toString`, `Math.min`). A helper class of the probe's own is invisible to the
  loader that defines the patched class, and the player is kicked with the agent's own
  `NoClassDefFoundError`.
- Hook `net/minecraft/network/protocol/common/custom/CustomPacketPayload$1`, not
  `NetworkRegistry.getCodec`. NeoForge 21.1.268 resolves the codec from the registry map
  inside that anonymous class; `getCodec` is only the fallback for unknown ids, so it
  prints nothing for the payload that breaks.

Launch from the Play button. `prismlauncher.exe --launch "<instance>"` only opens the
instance window, and Prism empties `JoinWorldOnLaunch` on start, so a scripted launch
never auto-joins.

## Dead ends

Every item below cost time on 2026-12-11; do not repeat them.

### A probe on `NetworkRegistry.getCodec` prints nothing

NeoForge 21.1.268 resolves a payload codec from the registry map inside
`CustomPacketPayload$1.findCodec`; `NetworkRegistry.getCodec` is only the fallback
for unregistered ids. Hook the anonymous codec class instead.

### The agent compiles but never runs

A jar compiled for Java 25 has class version 69 and the game runs Java 21
(class version 65), so `-javaagent` fails before `premain` and nothing appears in
any log. Compile with `--release 21`.

### `NoClassDefFoundError` for the probe's own class

An agent class on `Boot-Class-Path` is visible to itself but not to the class
loader that defines the transformed class, so injected calls to
`payloadprobe.Probe.log(...)` throw inside the game, and the player is kicked with
the agent's own exception. Either inject only JDK calls (`System.err`) or load the
helper through its own `URLClassLoader`.

### Launching the instance from the command line

`prismlauncher.exe --launch "Sighmonk Modpack 1.21.1"` on Prism 11 only opens the
instance window; unquoted, it fails with `Launch command requires an valid instance
ID`. Running the logged Java command by hand fails too - the first attempt treats
part of the instance name as the main class, and a corrected command dies with
`!![Fatal]!Launch aborted by the launcher`. Use the Launch button.

### KubeJS is Rhino, not a browser

- `obj.getClass()` on a wrapped Java object throws
  `TypeError: Cannot find function getClass in object ...`; KubeJS installs a
  `ClassShutter`. Reflection into a mod's private fields is not available - use the
  mod's public API.
- `const` or `let` inside a `try` block throws `InternalError: redeclaration of
  var handler`. Declare every local as `var` at the top of the function.
- `java.nio.file.Files` is blocked by KubeJS' class filter:
  `InternalError: Failed to load Java class 'java.nio.file.Files': Class is not allowed
  by class filter!`. Use a `Path` you already have and call `.toFile().delete()`, and
  never assume a `Java.loadClass` succeeded.
- Both failures above are swallowed by a `try`/`catch` that only warns once, so the
  script looks "installed" while doing nothing. Read the first world load in
  `latest.log`, not the absence of a crash. On 2026-12-14 exactly this happened: a
  `ServerEvents.loaded` sweep that deleted the pin file never ran, and the join still
  failed.

### A fix that is not merged is not a fix

`sync-instance.ps1` installs from the repository state. Twice the working fix sat
uncommitted in the local tree while the sync ran from `origin/main`, so the instance
got the old file back and the bug reappeared. Commit, merge and re-sync - and check
the file in the instance (`Select-String -Path ...\kubejs\server_scripts\sighmonk_quest_hud.js -Pattern clearPin`)
before saying it is fixed.

### Other errors that look related but are not

- `A configuration server binding already exists` from
  `cozys-improved-wolves` appears only after a failed load leaves the integrated
  server alive. 2.2.0 and 2.3.0 have identical binding code, so downgrading does
  nothing.
- `ThreadLocalRandom accessed from a different thread` from C2ME aborts **world
  creation** when FamiliarsLib rebuilds its compendium during the tag reload; it is
  fixed by `config/c2me.toml` with `enforceSafeWorldRandomAccess = false`.
- `Error upgrading chunk ... to "minecraft:biomes"` or `Failed to load chunk` with
  `InvalidInjectionException` on
  `Beardifier::subterrous$modifyTerrainAdjustment ... cannot inject into ... merged
  by c2me ... MixinStructureWeightSampler` aborts chunk generation: a new world
  freezes at 0% on the generation screen, and an existing world shows "Failed to
  load chunk" and writes `debug/chunk-<world>-*.txt` reports. Subterrous 1.0.0's
  `BeardifierMixin` conflicts with C2ME's StructureWeightSampler optimization
  (`Heccology/Subterrous#1`); it is fixed by `config/c2me.toml` with
  `[vanillaWorldGenOptimizations] optimizeStructureWeightSampler = false`, which
  keeps the rest of C2ME enabled.
- `Failed to load function h-nigh:ref/tick/...creeper_overhaul` and the
  `create_ironworks` / `cataclysm_spellbooks` recipe parse errors are data packs
  referencing content their mods dropped. They log errors but never disconnect.

## Rules that keep this from coming back

- A packet whose length depends on data the client may not have yet must not be
  decoded conditionally. Patrol for `Optional.ifPresent` around a buffer read in any
  mod's `decode`; the fix belongs in the decoder, not in the sender.
- Pins stay session state: `clearPin` on login and logout, and the auto-pin waits for
  `JOIN_GRACE_TICKS`. That is hygiene, not the safety net - the mixin is.
- Anything sent to the client during login must be written so an unknown id costs
  zero bytes, or it must be delayed until the client knows the id.
- If another packet gains the same `Optional.ifPresent(readNbt)` shape, the durable
  fix is a mixin on `decode` that always consumes the NBT, like the two in
  `sighmonk-core`.
- A diagnostic `-javaagent`, `WrapperCommand` or `JoinWorldOnLaunch` must be reset
  on the instance after the investigation.
