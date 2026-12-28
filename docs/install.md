# Installing Foursworn

The pack has 291 mods in source: Minecraft 1.21.1, NeoForge 21.1.268, Java 21.
A client installation gets 290 mods; a dedicated server gets 231.

## What you need

- Minecraft: Java Edition with a Microsoft account
- Java 21, 64-bit (Temurin is the safe pick)
- 6 GB of RAM assigned to the instance - Distant Horizons and the full mod list
  do not fit comfortably in the default 2 GB
- Roughly 3 GB of free disk after the first launch

## Fastest: Prism Launcher

1. Download `foursworn-vX.Y.Z-client.mrpack` from the repository Releases page.
2. Prism Launcher -> **Add Instance** -> **Import from file** -> pick the
   `.mrpack` -> **OK**.
3. Prism creates a 1.21.1 NeoForge instance. If it asks for a Java runtime, pick
   a 21 install; Prism usually finds one on its own.
4. Open the instance settings -> **Memory**: set at least 6144 MiB.
5. Launch. Play a **new world** (see [First launch](#first-launch)).

**Modrinth App** works the same way: Add instance -> From file -> select the
`.mrpack`. MultiMC and ATLauncher can import the format too.

The import needs internet: most mods are downloaded from `cdn.modrinth.com`, the
Sighmonk mods and the patched Odyssey Quests build from their GitHub releases,
and the three CurseForge-only mods are bundled inside the `.mrpack`.

## Dedicated server

Every release ships two files:

| File | For |
| --- | --- |
| `foursworn-vX.Y.Z-client.mrpack` | players, singleplayer |
| `foursworn-vX.Y.Z-server.mrpack` | a dedicated NeoForge server |

The server file has 231 mods and drops the 60 client-only ones (Sodium,
EntityCulling, ImmediatelyFast, Xaero's maps, AppleSkin, Continuity, Reese's
Sodium Options, Sodium Extra, Dynamic FPS, Vanillin, Flerovium, Gnetum, Kerria,
Async Logger, AsyncParticles, ...). YDM's Weapon Master and Loot Journal stay in
both files because their payload channels must exist on the server; without them
NeoForge rejects the matching client during configuration (#573). The client file
has 290 mods and drops `NetherPortalFix`, which only does something on the logical
server. Everything else is in both.

Use a fresh server directory and the same pack version as every player.
`Better Compatibility Checker` compares the pack version on join.

### Requirements

- Java 21, 64-bit (Temurin is the safe pick)
- NeoForge 21.1.268, the same loader as the client pack
- at least 4 GB of RAM for the server, 6 GB recommended
- TCP `25565` (change it in `server.properties` if needed)
- UDP `24454` if Simple Voice Chat is enabled

### Option A: hosting panel

Import `foursworn-vX.Y.Z-server.mrpack` as a Modrinth pack, or upload it to the
panel's pack installer. Select Java 21, NeoForge 21.1.268 and at least 4 GB of
RAM, then start the server once so it creates `server.properties`, `eula.txt`
and the world.

### Option B: manual install

1. Download `foursworn-vX.Y.Z-server.mrpack` from the release, plus the NeoForge
   21.1.268 installer from `neoforged.net`.
2. In an empty server directory run:

   ```powershell
   java -jar neoforge-21.1.268-installer.jar --installServer
   ```

3. Open the `.mrpack` as a zip and copy the contents of `overrides/` into the
   server directory, preserving the folder layout (`config/`, `kubejs/`, and the
   bundled `mods/` jars).
4. Read `modrinth.index.json` from the same zip. For every entry in `files`,
   download `downloads[0]` to the relative `path` in the server directory and
   check the file against the listed SHA-512 (or SHA-1) hash. Do not copy jars
   from a client instance: the client-only mods listed above must stay out of the
   server.
5. Open `eula.txt`, set `eula=true`, then edit `server.properties`: keep
   `online-mode=true`, set a whitelist if the server is public and choose the
   port.
6. Start the server with `run.bat` on Windows or `./run.sh` on Linux. A first
   launch takes a few minutes while the mods create their configuration and the
   world generates.

### Updating an existing server

1. Stop the server and make a backup of the world and `server.properties`.
2. Download the new `foursworn-vX.Y.Z-server.mrpack` for the same version as
   the clients.
3. Replace `config/`, `kubejs/` and the mods listed in `modrinth.index.json`
   with the new files. Delete jars that are no longer in that index so two
   versions of the same mod cannot load together.
4. Keep the world, `server.properties`, `whitelist.json` and other runtime files.
5. Start the server and check the log for the pack version and mod count before
   players connect.

A dedicated server with world generation and the full mod list needs more
memory than the default 1-2 GB; start with 4 GB and raise it if the log has
out-of-memory errors or chunk generation causes long pauses.

### Joining problems

If a player is disconnected as soon as they join, check the client log for
`custom_payload`, `DecoderException` or `bytes extra` and see
[join-disconnect.md](join-disconnect.md). The server and every client must
both contain the patched Odyssey Quests jar pinned by the pack.

## From source (contributors)

Windows with PowerShell and Git:

```powershell
git clone https://github.com/sighmonk/foursworn.git
cd foursworn
.\scripts\get-tools.ps1
.\scripts\sync-instance.ps1 -DryRun
.\scripts\sync-instance.ps1 -InstancePath "C:\path\to\PrismLauncher\instances\<instance>"
```

`sync-instance.ps1` overwrites the instance `mods/` and every file the pack ships.
It does not touch saves, options or logs. It also installs the pinned shader and
selects it in `config/iris.properties` with `enableShaders=false`, so shaders are
off by default - see [Shaders](#shaders). Distant Horizons also ships with LOD
rendering disabled until you enable it.

## Shaders

`.\scripts\sync-instance.ps1` downloads the pinned Complementary Reimagined build
from the official Modrinth CDN, verifies its SHA-512, puts it in
`<instance>/shaderpacks/` and selects it in `<instance>/config/iris.properties` with
`enableShaders=false` (off by default). Nothing is committed: the shader is not
redistributed by this pack and never enters the `.mrpack`.

- If the zip is already present with a matching hash, the download is skipped.
- `-DryRun` prints what it would download and which keys it would set, without
  writing anything.
- To turn shaders on, set `enableShaders=true` in `config/iris.properties`, choose
  Complementary Reimagined under **Options -> Video Settings -> Shader Packs**, or
  press `F7` in game.
- `.mrpack` players do not get the shader automatically: install Complementary
  Reimagined from Modrinth once, then select it on the same screen.

Distant Horizons ships with LOD rendering off (`rendererMode = "DISABLED"` in
`config/DistantHorizons.toml`). To enable it, use the Distant Horizons settings
button in **Options -> Video Settings** and turn on **Enable Rendering**; leave it
off if the first LOD pass makes your hardware struggle.

New players get a one-time chat notice on their first world join naming both optional
toggles and how to enable them.


## First launch

- Every mod writes its config once; Distant Horizons and shaders are off by default
  and can be enabled from their settings screens. If you turn on Distant Horizons,
  its first level-of-detail pass takes a few minutes.
- Start a new world. Terralith, Tectonic, Incendium and Nullscape only shape
  terrain that has not been generated yet, and an old world keeps its old terrain.
- If something crashes, Not Enough Crashes returns to the title screen instead of
  killing the client; the reason is in `logs/latest.log`.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| the game does not start and the log mentions Java | install Java 21 and select it in the instance settings |
| stutter or out-of-memory | raise memory to 6144-8192 MiB and close other applications |
| "Invalid configuration" on the skills screen | report it with `latest.log`; search the log for `puffish_skills` |
| the world looks vanilla | the world was created before the worldgen mods were added; make a new one |
| a crash report names a mod file | send `logs/latest.log` and the crash report, not just the exit code |
