# Installing Foursworn

The pack is client-side: Minecraft 1.21.1, NeoForge 21.1.268, Java 21, 253 mods.

## What you need

- Minecraft: Java Edition with a Microsoft account
- Java 21, 64-bit (Temurin is the safe pick)
- 6 GB of RAM assigned to the instance - Distant Horizons and 253 mods do not fit
  comfortably in the default 2 GB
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

The import needs internet: 244 mods are downloaded from `cdn.modrinth.com`, six
from the `sighmonk-mods` GitHub release, and the three CurseForge-only mods are
bundled inside the `.mrpack`.

## Dedicated server

Every release ships two files:

| File | For |
| --- | --- |
| `foursworn-vX.Y.Z-client.mrpack` | players, singleplayer |
| `foursworn-vX.Y.Z-server.mrpack` | a dedicated NeoForge server |

The server file drops the 40 client-only mods (Sodium, EntityCulling,
ImmediatelyFast, Xaero's maps, AppleSkin, ...); the client file drops
`NetherPortalFix`, which only does something on the logical server. Everything
else is in both.

A dedicated server needs Java 21, NeoForge 21.1.268 and at least 4 GB of RAM.
Hosting panels and tools that accept Modrinth packs can import the server file
directly. If yours cannot, the file is a zip: unpack `overrides/` into the server
directory and download every file listed in `modrinth.index.json` to the same
relative path.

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
selects it in `config/iris.properties` - see [Shaders](#shaders).

## Shaders

`.\scripts\sync-instance.ps1` downloads the pinned Complementary Reimagined build
from the official Modrinth CDN, verifies its SHA-512, puts it in
`<instance>/shaderpacks/` and selects it in `<instance>/config/iris.properties`.
Nothing is committed: the shader is not redistributed by this pack and never enters
the `.mrpack`.

- If the zip is already present with a matching hash, the download is skipped.
- `-DryRun` prints what it would download and which keys it would set, without
  writing anything.
- To turn shaders off, set `enableShaders=false` in `config/iris.properties` or use
  **Options -> Video Settings -> Shader Packs -> Off**. `F7` toggles them in game.
- `.mrpack` players do not get the shader automatically: install Complementary
  Reimagined from Modrinth once, then select it on the same screen.


## First launch

- The first start takes a few minutes: Distant Horizons builds its level-of-detail
  cache and every mod writes its config once.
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
