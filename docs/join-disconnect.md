# Connection lost on world join

A player joins a world and is immediately kicked with

```text
Internal Exception: io.netty.handler.codec.DecoderException:
Packet play/clientbound/minecraft:custom_payload (ClientboundCustomPayloadPacket)
was larger than I expected, found N bytes extra
```

This page records the 2026-12-11 investigation, the working fix, and the dead ends,
so the next occurrence can skip straight to the probe.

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



## Verifying a fix

The regression test is simply a join, because the progress packet is sent on every
join:

1. `.\scripts\sync-instance.ps1`, launch, join a new world.
2. In `logs/latest.log` there must be no `bytes extra` and no
   `Client disconnected with reason`.
3. To confirm the patch is live rather than the symptom being absent by luck, run the
   probe below: every `P8OUT` must print `0`.

If a join still fails, delete the stale save data and retry - it is only a list of ids:

```powershell
$saves = "$env:APPDATA\PrismLauncher\instances\Sighmonk Modpack 1.21.1\minecraft\saves"
Get-ChildItem $saves -Directory | ForEach-Object {
    Remove-Item (Join-Path $_.FullName 'data\heracles_pinned_quests.dat') -ErrorAction SilentlyContinue
}
```



## Payload probe: naming the real culprit

The exception does not name the payload. This probe does. It is a `-javaagent`
that rewrites one vanilla method and prints the payload id plus the bytes left in
the buffer.

### Printing the id (added 2026-12-14)

The first version only printed byte counts, so the offending packet had to be inferred
from its size. Printing the id is one extra call and removes the guessing: at
`visitCode`, before the delegate runs, the buffer still starts with the payload id as a
UTF-8 resource location, so dumping the head of the buffer names it.

```java
// injected at the start of CustomPacketPayload$1#decode, with `buf` = local 1
sink.append(buf.toString(buf.readerIndex(), Math.min(buf.readableBytes(), 48), StandardCharsets.UTF_8));
```

`ByteBuf.toString(int, int, Charset)` and `Math.min` are enough; no helper class, which
is what keeps the agent clear of the `NoClassDefFoundError` dead end below. With that in
place the log reads `P8IN  heracles:main/v1/heracles/sync_quest_progress` and the
`P8OUT` line right after it carries the leftover count.

### Build the agent

Requires JDK 21 (`--release 21` matters, see the dead ends) and the ASM jar from
the Prism libraries.


```powershell
$d = "$env:TEMP\payloadprobe"
New-Item -ItemType Directory -Force "$d\src\payloadprobe","$d\classes","$d\fat" | Out-Null
$asm = "$env:APPDATA\PrismLauncher\libraries\org\ow2\asm\asm\9.10.1\asm-9.10.1.jar"
$jdk = "$env:APPDATA\PrismLauncher\java\eclipse_temurin_jre21.0.9+10\bin"
```

`$d\src\payloadprobe\Agent.java`:

```java
package payloadprobe;

import java.lang.instrument.ClassFileTransformer;
import java.lang.instrument.Instrumentation;
import java.security.ProtectionDomain;

public final class Agent {
    public static void premain(String args, Instrumentation inst) {
        System.err.println("P8 premain");
        inst.addTransformer(new ClassFileTransformer() {
            @Override
            public byte[] transform(ClassLoader loader, String name, Class<?> type,
                    ProtectionDomain domain, byte[] bytes) {
                if (bytes == null) return null;
                if (!"net/minecraft/network/protocol/common/custom/CustomPacketPayload$1".equals(name)) return null;
                return Patcher.patch(bytes);
            }
        });
        System.err.println("P8 installed");
    }
    private Agent() {}
}
```

`$d\src\payloadprobe\Patcher.java` - injects logging only with JDK classes, never
with a helper of its own (that is a dead end):

```java
package payloadprobe;

import org.objectweb.asm.*;

public final class Patcher {
    private static final String DEC = "(Lnet/minecraft/network/FriendlyByteBuf;)Lnet/minecraft/network/protocol/common/custom/CustomPacketPayload;";
    private static final String BUF = "net/minecraft/network/FriendlyByteBuf";

    public static byte[] patch(byte[] bytes) {
        ClassReader reader = new ClassReader(bytes);
        ClassWriter writer = new ClassWriter(reader, ClassWriter.COMPUTE_MAXS);
        reader.accept(new ClassVisitor(Opcodes.ASM9, writer) {
            @Override
            public MethodVisitor visitMethod(int a, String method, String desc, String sig, String[] ex) {
                MethodVisitor mv = super.visitMethod(a, method, desc, sig, ex);
                if (!"decode".equals(method) || !DEC.equals(desc)) return mv;
                return new MethodVisitor(Opcodes.ASM9, mv) {
                    @Override
                    public void visitCode() {
                        super.visitCode();
                        begin("P8 ");
                        super.visitVarInsn(Opcodes.ALOAD, 1);
                        super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, BUF, "readableBytes", "()I", false);
                        super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, "java/lang/StringBuilder", "append", "(I)Ljava/lang/StringBuilder;", false);
                        end();
                    }
                    @Override
                    public void visitInsn(int opcode) {
                        if (opcode == Opcodes.ARETURN) {
                            begin("P8EXIT ");
                            super.visitVarInsn(Opcodes.ALOAD, 1);
                            super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, BUF, "readableBytes", "()I", false);
                            super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, "java/lang/StringBuilder", "append", "(I)Ljava/lang/StringBuilder;", false);
                            end();
                        }
                        super.visitInsn(opcode);
                    }
                    private void begin(String text) {
                        super.visitFieldInsn(Opcodes.GETSTATIC, "java/lang/System", "err", "Ljava/io/PrintStream;");
                        super.visitTypeInsn(Opcodes.NEW, "java/lang/StringBuilder");
                        super.visitInsn(Opcodes.DUP);
                        super.visitMethodInsn(Opcodes.INVOKESPECIAL, "java/lang/StringBuilder", "<init>", "()V", false);
                        super.visitLdcInsn(text);
                        super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, "java/lang/StringBuilder", "append", "(Ljava/lang/String;)Ljava/lang/StringBuilder;", false);
                    }
                    private void end() {
                        super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, "java/lang/StringBuilder", "toString", "()Ljava/lang/String;", false);
                        super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, "java/io/PrintStream", "println", "(Ljava/lang/String;)V", false);
                    }
                };
            }
        }, 0);
        return writer.toByteArray();
    }
    private Patcher() {}
}
```

Package it as a fat jar so ASM travels with the agent:

```powershell
& "$jdk\javac.exe" --release 21 -cp $asm -d "$d\classes" "$d\src\payloadprobe\Agent.java" "$d\src\payloadprobe\Patcher.java"
Copy-Item "$d\classes\payloadprobe" "$d\fat\payloadprobe" -Recurse -Force
Push-Location "$d\fat"; & "$jdk\jar.exe" xf $asm; Pop-Location
@'
Premain-Class: payloadprobe.Agent
'@ | Set-Content "$d\manifest.txt" -Encoding ascii
Push-Location "$d\fat"; & "$jdk\jar.exe" cfm "$d\probe.jar" "$d\manifest.txt" payloadprobe org; Pop-Location
```

### Run it

The instance JVM arguments live in `instance.cfg`; edit the file while Prism is
closed, launch from Prism, then **reset the line to empty afterwards**.

```powershell
$cfg = "$env:APPDATA\PrismLauncher\instances\Sighmonk Modpack 1.21.1\instance.cfg"
$t = Get-Content $cfg -Raw
$t = $t -replace '(?m)^JvmArgs=.*$', ('JvmArgs="-javaagent:' + $env:TEMP + '/payloadprobe/probe.jar"')
Set-Content -Path $cfg -Value $t -Encoding utf8 -NoNewline
```

Join the world, then read `logs/latest.log` - the game redirects `System.err` into
it, so the lines arrive as `[STDERR]: P8 ...`:

```text
P8 135                       <- readableBytes when decode starts
P8EXIT 71                    <- readableBytes when decode returns
```

The `P8EXIT` with a non-zero value immediately before the `Exception caught in
connection` line names the offender. In this incident it was
`heracles:main/v1/heracles/sync_pinned_quests` with `135` in and `71` left.

### Clean up

```powershell
$cfg = "$env:APPDATA\PrismLauncher\instances\Sighmonk Modpack 1.21.1\instance.cfg"
$t = (Get-Content $cfg -Raw) -replace '(?m)^JvmArgs=.*$', 'JvmArgs=""'
Set-Content -Path $cfg -Value $t -Encoding utf8 -NoNewline
```

Also check that `JoinWorldOnLaunch` and `WrapperCommand` are empty - earlier
attempts set them and left them behind.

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
- Both failures above are swallowed by a `try`/`catch` that only warns once, so the
  script looks "installed" while doing nothing. Read the first world load in
  `latest.log`, not the absence of a crash.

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
