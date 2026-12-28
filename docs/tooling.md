# Tooling

The scripts do all the work: fetch packwiz, validate, generate the keybind map,
rebuild the credits, sync, and export release artifacts. They are PowerShell,
use `Set-StrictMode -Version Latest`
and `$ErrorActionPreference = 'Stop'`, and expect PowerShell 5.1 or newer. Java 21
must be on `PATH` or in `JAVA_HOME` for the sync.

## [get-tools.ps1](../scripts/get-tools.ps1)

Creates `tools/` and downloads:

| Target | Source |
| --- | --- |
| `tools/packwiz.exe` | nightly build archive from the packwiz Go workflow, with `go install github.com/packwiz/packwiz@latest` as a fallback |
| `tools/packwiz-installer-bootstrap.jar` | latest release of `packwiz-installer-bootstrap` |

The nightly archive comes from `nightly.link`, which has no uptime guarantee.
The script retries the download three times with a growing delay and then builds
packwiz from the Go module proxy, so the release workflow only needs the Go
toolchain that GitHub runners already ship.

It is idempotent: an existing file is reported as `= unchanged` and skipped. To
refresh a stale tool, delete that file and run the script again. `tools/` is
gitignored; a fresh clone starts without it and `sync-instance.ps1` calls this
script automatically.

## [validate.ps1](../scripts/validate.ps1)

Run this after every change to `config/`, `mods/` or `pack.toml`.

1. Parses every `*.json` under the repository except `tools/`, `dist/` and `.git/`,
   and prints `ok <path>` or `FAIL <path> : <reason>`.
2. Requires every `mods/*.pw.toml` to contain a `[download]` section, which catches
   a hand-written metadata file with no URL or hash.
3. Runs `tools/packwiz.exe refresh` when the binary exists, regenerating
   `index.toml` and `pack.toml`'s index hash. This is the only supported way to
   update `index.toml`; a hand-edited index fails with a hash mismatch on install.
4. Verifies `index.toml` against the working tree: every listed file exists and
   its SHA-256 matches, every file under `config/` and `mods/` is listed, and
   `pack.toml`'s `[index] hash` matches `index.toml`. CI has no packwiz binary,
   so this step is what proves the index there.
5. Runs `scripts/generate-keybind-map.ps1 -Check` and fails when
   `docs/keybinds.md` or `docs/keybinds.svg` no longer matches
   `config/defaultoptions/keybindings.txt`.
6. Runs `scripts/generate-skill-trees.ps1 -Check` and fails when
   `docs/skills.html` no longer matches `config/puffish_skills`.
7. Runs `scripts/validate-skills.ps1` and fails when a Pufferfish skill tree is
   structurally broken (see below).
8. Exits `1` if any check failed, `0` otherwise. Without `tools/` it prints
   `skip packwiz refresh` and still checks JSON, mod metadata, the generated docs
   and the index.

## [generate-keybind-map.ps1](../scripts/generate-keybind-map.ps1)

Turns the bindings in `config/defaultoptions/keybindings.txt` into the generated
files under `docs/`:

| Input | Output |
| --- | --- |
| `key_*` lines in `config/defaultoptions/keybindings.txt` | `docs/keybinds.svg`, `docs/keybinds.md` and `docs/keybinds.html` |
| `scripts/keybind-map.json` | labels, groups, mod slugs and excluded actions |

`keybinds.html` is the interactive view: it is generated from the same data and
filters the keyboard and the tables when you click `Ctrl`, `Alt` or `Shift`. The
Markdown page keeps the static SVG because GitHub does not run JavaScript.

```powershell
.\scripts\generate-keybind-map.ps1          # writes the page when it changed
.\scripts\generate-keybind-map.ps1 -Check   # fails when the page is stale
```

Only bindings that differ from the vanilla default and are not `key.keyboard.unknown`
reach the output. A modifier suffix (`:SHIFT`, `:CONTROL`, `:ALT`) becomes a combo
such as `Shift+E`. Mod display names are read from `mods/<slug>.pw.toml`, so a renamed
mod shows up renamed; an action with no entry in the mapping file is grouped as Other
and the script prints its id so the mapping can be extended. The script writes nothing
when the generated text is identical, and `validate.ps1` runs it with `-Check` so a
binding changed without regenerating fails CI.

## [generate-skill-trees.ps1](../scripts/generate-skill-trees.ps1)

Turns the Pufferfish Skills data into one self-contained page,
[skills.html](skills.html):

| Input | Output |
| --- | --- |
| `config/puffish_skills/config.json` | tab order and the category list |
| `categories/<id>/category.json` | tab title, descriptions, starting points, spend limit, colour |
| `categories/<id>/skills.json` | node positions and roots |
| `categories/<id>/definitions.json` | title, description, cost, `required_spent_points`, rewards |
| `categories/<id>/connections.json` | normal and exclusive edges |

```powershell
.\scripts\generate-skill-trees.ps1          # writes the page when it changed
.\scripts\generate-skill-trees.ps1 -Check   # fails when the page is stale
```

The page has a tab per category plus an **All trees** tab. All trees puts the base
tree and the Draconic Legacy tree in the top row, then packs every class tree in the
second row and every subclass tree in the rows below, four trees per row. Rows are
packed left to right as a whole, and the bounds include the node cards (168x76), so two
trees can never overlap. The layout is
computed from the JSON bounds, not hardcoded: cross-tree links come from the
`puffish_skills:command` reward whose `unlock_command` adds a
`sighmonk_class_*` or `sighmonk_tree_*` tag for another category. Each node card shows
its title, its generated description and its point cost, with `required_spent_points`
as a coloured pill; the tooltip adds the humanised attribute rewards, the class flag it
sets and its exclusive neighbours. The Draconic Legacy and class views also carry
coloured callout notes that explain the class pick and the subclass lock. Hovering dims
everything that is not directly
connected. Tabs are deep-linkable (`#summoner`), and every view zooms and pans.

The script is read-only: it writes `docs/skills.html` and nothing else. Missing
definitions or connections do not break the page; they print as `hint <text>` so
the tree can still be inspected while the JSON is fixed. `validate.ps1` runs it
with `-Check`, so a tree edit without regenerating fails CI.

## [validate-skills.ps1](../scripts/validate-skills.ps1)

Deep validation of `config/puffish_skills`, called from `validate.ps1` so CI
catches structural mistakes before a client launch prints "Invalid configuration":

- every category in `config.json` matches `[a-z0-9_-]+` and has `category.json`,
  `definitions.json`, `skills.json` and `connections.json`
- every connection endpoint exists in `skills.json`
- every skill's `definition` exists in `definitions.json`
- every category has exactly one `root: true` skill and every skill is reachable
  from it
- positions keep the tree grid (x on the 90 px tier grid with one 180 px phase per
  category, y on a 60 px or 96 px step) with no overlapping nodes
- `puffish_skills:attribute` rewards use valid vanilla 1.21.1
  `minecraft:generic.*` ids, and well-formed modded ids elsewhere

```powershell
.\scripts\validate-skills.ps1
```

It exits `1` with the failing file and reason, `0` otherwise. Pufferfish skill ids
stay permanent, so this is a structural check, not a rename helper.

## [generate-wither-mausoleum.py](../scripts/generate-wither-mausoleum.py)

Generates the Wither Mausoleum structure template used by the
`sighmonk-boss-arenas` Paxi datapack. The script has no third-party
dependencies and writes the structure NBT directly:

```powershell
python scripts\generate-wither-mausoleum.py
```

The output is deterministic; re-running it without a layout change leaves the
NBT byte-identical. `validate.ps1` checks that every datapack `.nbt` file is
gzip-compressed, and `/place structure sighmonk:wither_mausoleum` is the visual
check.

## [generate-credits.ps1](../scripts/generate-credits.ps1)

Rebuilds [CREDITS.md](../CREDITS.md) from `mods/*.pw.toml`:

- Modrinth mods: title, authors, licence and link from the Modrinth API
  (`/projects` and `/team/<id>/members`, falling back to search when a team hides
  its member list).
- CurseForge mods: from the `$curseforge` table at the top of the script, because
  CurseForge has no anonymous API for author or licence data. Adding or removing a
  CurseForge mod means editing that table, and the script fails when an id is
  missing.
- Sighmonk mods: linked to the `sighmonk-mods` releases.

Run it by hand after adding, removing or replacing a mod, then commit the
regenerated file:

```powershell
pwsh scripts\generate-credits.ps1
```

It needs the network, so `validate.ps1` does not run it and CI does not check it.

## [sync-instance.ps1](../scripts/sync-instance.ps1)

Installs the pack into the Prism instance, using the pack as the source.

```powershell
.\scripts\sync-instance.ps1 -DryRun   # print the installer command, change nothing
.\scripts\sync-instance.ps1           # refresh, serve, install
```

What it does, in order:

1. Fetches tools if either binary is missing, and fails unless
   `<InstancePath>\minecraft` exists.
2. Resolves `java` from `JAVA_HOME\bin\java.exe`, falling back to `PATH`.
3. Runs `packwiz refresh`.
4. Picks a free loopback port unless `-Port` is given.
5. Starts `packwiz serve --port <port>` in this repository and polls
   `http://localhost:<port>/pack.toml` for up to 30 seconds.
6. Runs `java -jar tools\packwiz-installer-bootstrap.jar -g <pack-url>` with the
   instance's `minecraft/` folder as the working directory, then stops the server.

Parameters:

| Parameter | Default | Notes |
| --- | --- | --- |
| `-InstancePath` | `$env:APPDATA\PrismLauncher\instances\Foursworn 1.21.1` | must contain a `minecraft` subfolder |
| `-Port` | `0` (pick a free port) | set it only to debug a serving problem |
| `-DryRun` | off | validates and prints the command without installing |

The install overwrites the instance's `mods/` folder and every file the pack ships.
It does not touch saves, options, logs or crash reports.

## [check-instance.ps1](../scripts/check-instance.ps1)

Read-only drift check between the pack in the repository and a Prism instance:
answers "did the sync actually go through, and is something left over".

```powershell
.\scripts\check-instance.ps1
.\scripts\check-instance.ps1 -InstancePath "<instance>"
```

It resolves the default instance the same way `sync-instance.ps1` does, then
compares `index.toml` with the instance's `minecraft/` folder:

- every shipped file (`config/`, `kubejs/` and root overrides) that is missing from
  the instance or whose SHA-256 differs from the index hash;
- every `mods/*.pw.toml` entry without its jar in the instance (server-only mods are
  skipped, because the client install does not receive them);
- every `mods/*.jar` in the instance that has no matching metadata file, except the
  dev `sighmonk_testkit-*.jar` that `agent-testkit.ps1 -Action install` adds: it is
  printed as an `agent   testkit` line and not counted as drift.

Extra files under the instance's `config/` or `kubejs/` are not reported: mods write
their own configs there at runtime. The script prints one `drift` line per difference
and exits `1`; a clean instance prints `ok instance matches the pack` and exits `0`.
The fix is `.\scripts\sync-instance.ps1`, then remove the extra jars it listed.

## [check-client-log.ps1](../scripts/check-client-log.ps1)

Scans a Prism client `logs/latest.log` for the pack's known failure patterns and
points every hit at the doc that explains it.

```powershell
.\scripts\check-client-log.ps1
.\scripts\check-client-log.ps1 -LogPath "<log file>" -ShowIgnored
```

The patterns are data in [client-log-patterns.json](../scripts/client-log-patterns.json),
so adding a newly recognised log line is a JSON edit, not a script change. Each entry
has a `name`, a `regex`, the `doc` to read, and optionally `"ignore": true` for
third-party noise documented in [performance.md](performance.md#known-third-party-noise).
Matching stops at the first entry that fits a line, so specific ignore entries come
before the generic failure patterns.

- Failure matches print `FAIL`, the line number, the pattern name, the matched line and
  the doc path, and the script exits `1` when there is at least one.
- Ignored noise is counted per pattern instead of flooding the output; pass
  `-ShowIgnored` to print every ignored line with its number.
- A clean log prints `ok no known failure patterns` and exits `0`.

The default log path resolves the Prism instance the same way `check-instance.ps1`
does. This does not replace opening the skills screen in game: a malformed tree still
needs the visual check after a load.

## [server-console.ps1](../scripts/server-console.ps1)

Small RCON client for the running dedicated server, implemented over a plain TCP
socket with no extra dependencies. It sends commands and prints the responses; it
never starts or stops the server. The server needs `enable-rcon=true` and
`rcon.password` in `server.properties` - see
[playtest.md](playtest.md#rcon-console) for the setup.

```powershell
$env:FOURSWORN_RCON_PASSWORD = '<rcon.password>'
.\scripts\server-console.ps1 -Command "list"
.\scripts\server-console.ps1 -Command "kubejs reload" -WaitFor "reload"
.\scripts\server-console.ps1 -Commands .\smoke-commands.txt
```

| Parameter | Default | Notes |
| --- | --- | --- |
| `-Server` | `FOURSWORN_RCON_HOST`, then `127.0.0.1` | host of the dedicated server |
| `-Port` | `FOURSWORN_RCON_PORT`, then `25575` | RCON port |
| `-Password` | `FOURSWORN_RCON_PASSWORD` | never written to the repository or the output |
| `-Command` | - | one command, response printed |
| `-WaitFor` | - | regex; repeat `-Command` every 500 ms until the response matches |
| `-TimeoutSeconds` | `30` | deadline for `-WaitFor`; exits `1` when it expires |
| `-Commands` | - | file with one command per line, `#` and blank lines skipped |
| `-ReadTimeoutSeconds` | `10` | how long one command may wait for its response |

The client handles the Source RCON framing (length-prefixed little-endian
packets), authentication failure (`id -1`), a leading empty packet before the auth
response and multi-packet responses. A connection error, wrong password, timeout or
protocol mismatch fails with a short message and a non-zero exit code.

## [playtest.ps1](../scripts/playtest.ps1)

Switches the endgame between the friends playtest and the custom fights.

```powershell
.\scripts\playtest.ps1 -Enable    # trophy recipes + real buffed dragon
.\scripts\playtest.ps1 -Disable   # custom apocalypse bosses + custom reborn dragon
```

`-Enable` moves the WIP originals into `wip/`, restores the playtest variants from
`wip/playtest/` and leaves the playtest endgame live. `-Disable` reverses it and
puts the custom fights back. Both run `validate.ps1` at the end, so a broken swap
fails loudly.

The two states are the same tracked files in different places: the three Heracles
quests exist as a WIP original in `wip/` and as a playtest variant in
`wip/playtest/`, and the same applies to the Fiw shim and the playtest script.
Commit the result after a swap.

After `-Disable`, run `/function endfight:config/setup_config` once in every
existing world so the ordinary dragon returns to 500 health.

## [payload-probe.ps1](../scripts/payload-probe.ps1)

Builds the `-javaagent` payload probe that names the mod responsible for a
`custom_payload ... found N bytes extra` disconnect, and points an instance at it.

```powershell
.\scripts\payload-probe.ps1 -Install   # build, set JvmArgs on the instance
.\scripts\payload-probe.ps1            # build only, prints the jar path
.\scripts\payload-probe.ps1 -Remove    # reset JvmArgs
```

Join a world from the Play button, then read `logs/latest.log`: every decoded payload
logs `P8IN <id>` and `P8OUT <unread bytes>`, and the non-zero `P8OUT` before the
exception is the culprit. Compiles for Java 21 with only JDK calls in the injected
code; both are non-obvious and documented in
[join-disconnect.md](join-disconnect.md), which is the page to read first.

## [agent-game.ps1](../scripts/agent-game.ps1)

Lifecycle of the Prism instance an agent is allowed to drive: `Foursworn Agent`
under `%APPDATA%\PrismLauncher\instances`. The instance root carries a
`.foursworn-agent` marker and every action except `provision` refuses an instance
without it, so the player's `Foursworn 1.21.1` instance is never launched, stopped
or written over by the script.

```powershell
.\scripts\agent-game.ps1 -Action provision -DryRun
.\scripts\agent-game.ps1 -Action provision
.\scripts\agent-game.ps1 -Action launch -WaitFor "Sound engine started"
.\scripts\agent-game.ps1 -Action launch -World "Agent-flat" -Offline Agent
.\scripts\agent-game.ps1 -Action join-server -Server 127.0.0.1:25565
.\scripts\agent-game.ps1 -Action status
.\scripts\agent-game.ps1 -Action stop
```

- `provision` writes `mmc-pack.json` and `instance.cfg` from the donor packwiz
  instance (`-DonorInstancePath`, by default the one other packwiz instance), with a
  new uuid and `ManagedPack=false`, creates the marker and runs `sync-instance.ps1`
  against the new folder. The game folder is not copied. It refuses to write over
  an existing Prism instance that has no marker. A new folder is staged next to the
  target and moved into place, so a Prism launcher that is already open rescans the
  instances folder and picks the instance up; a launcher started before the folder
  is filled with its files stays unaware of it until the next restart.
- `launch` runs `prismlauncher -l "Foursworn Agent"`; `-World <saves folder>` adds
  `-w`, `-Profile <name>` adds `-a`, `-Offline <player>` adds `-o` (that player
  name, the configured account's UUID, no Microsoft session),
  `-Action join-server -Server host:port` adds `-s`. `-Offline` is for title-screen
  and log checks: in a world the joined player does not match the integrated
  server's singleplayer profile, so local commands get no operator rights and
  `Save and Quit to Title` hangs. World sessions belong to the configured profile
  (no `-Offline`); `agent-testkit.ps1` `world` and `quit` still work offline because
  it halts the integrated server itself
  ([#558](https://github.com/sighmonk/foursworn/issues/558)). The game process is
  found by the instance `minecraft` path in its command line, never by process
  name. A running Prism launcher that has not listed the instance yet (it was
  started before the instance existed) is reported at once instead of waiting out
  the timeout; restart the launcher and retry. `-w`, `-o` and `-a` are Prism
  Launcher 12.0.0 flags; an older launcher rejects them. `-World` (quick play) sets
  `hideOverlays = "RELOADING"` in the instance `config\rrls.toml` first: Remove
  Reloading Screen's default `ALL` closes the loading overlay early and the world
  then starts before mod loading finishes, which crashes the integrated server
  ([performance.md](performance.md#remove-reloading-screen-and-quick-play),
  [#545](https://github.com/sighmonk/foursworn/issues/545)). The value stays, so
  later launches of that instance show the initial loading screen.
- `-WaitFor <regex>` reads only the lines the new run appends to
  `logs/latest.log` and exits `1` on the timeout (180 s by default) or when the
  game exits first, printing the last `ERROR`/`FATAL` lines.
- `stop` sends the close request to the game window, force-kills after
  `-TimeoutSeconds` (30 by default) and closes the Prism launcher only when
  `launch` started it; a launcher the user already had open is left alone.
- `status` prints the game process, launcher, newest log and crash report and the
  state recorded in the gitignored `.agent/game-state.json`.

`-InstancePath` (or `FOURSWORN_AGENT_INSTANCE`) moves the target; `-PrismPath` (or
`FOURSWORN_PRISM`) overrides the launcher, which is otherwise looked up from the
running process, `C:\PrismLauncher\prismlauncher.exe` and the standard install
folders. `-DryRun` prints what an action would do and changes nothing.

The workflow across `agent-game.ps1`, `agent-log.ps1`, `agent-server.ps1`,
`agent-profile.ps1` and `agent-world.ps1` - setup, loops and what a run can prove -
is in [agent-testing.md](agent-testing.md).

## [agent-log.ps1](../scripts/agent-log.ps1)

Log tools for a running or finished game, built on the same `latest.log` and
`client-log-patterns.json` that [check-client-log.ps1](../scripts/check-client-log.ps1)
uses. Pick one mode per run.

```powershell
.\scripts\agent-log.ps1 -Wait "joined the game" -TimeoutSeconds 60
.\scripts\agent-log.ps1 -Chat -Since "\[CHAT\] /spark" -Until "Stopping!"
.\scripts\agent-log.ps1 -Spark
.\scripts\agent-log.ps1 -Summary
.\scripts\agent-log.ps1 -Summary -Since "Preparing spawn area" -Until "Stopping!"
.\scripts\agent-log.ps1 -Crash
```

- `-Wait <regex>` prints the first matching line and exits `0`; it only looks at lines
  written after the script started (pass `-IncludeExisting` to match the current
  contents). It keeps polling through a missing file or a rotation and exits `1`
  after `-TimeoutSeconds` (120 by default). `-WaitFor` on `agent-game.ps1` is for the
  launch; this one is for a running game (`[CHAT]` output, `joined the game`,
  `Stopping!`).
- `-Chat` prints `[CHAT]` lines from the `ChatComponent` logger only - mixin debug
  lines contain `[CHAT]` too. `-Since <regex>` starts the window at the first line
  matching the marker and `-Until <regex>` ends it at the first later match, both
  inclusive. `-Since` that matches nothing exits `1`; a missing `-Until` reads to the
  end of the file.
- `-Spark` lists spark profile links newest first, merged from
  `minecraft\config\spark\activity.json` and the log (`[CHAT]` lines and the
  server-side copy), so the link that lands in chat is on stdout.
  `-Wait "spark\.lucko\.me/"` waits for the next upload when the profiler is still
  running.
- `-Summary` groups WARN/ERROR/FATAL lines by logger and message signature with
  counts and the first line number. Lines matching an `ignore` entry in
  `client-log-patterns.json` are counted per pattern as noise; hits on a failure
  pattern print as `FAIL ... (see <doc>)` like `check-client-log.ps1`; the rest are
  the actionable groups (top 15). It also reports the newest crash report and
  `config\chunksmith\worldgen-faults.txt`.
- `-Crash` prints every crash report newest first: path, write time, `Description:`,
  `Time:` and the first exception line.

The instance is `-InstancePath`, else the marked `Foursworn Agent` instance, else
the one packwiz instance; `-LogPath` reads a single file and takes the instance
from a `<minecraft>\logs\` path when `-InstancePath` is not given. `-Since`,
`-Until` apply to `-Chat` and `-Summary`; `-IncludeExisting` and `-TimeoutSeconds`
apply to `-Wait`.

## [agent-testkit.ps1](../scripts/agent-testkit.ps1)

Client control through the dev-only `sighmonk-testkit` mod
([agent-testing.md](agent-testing.md#client-testkit)): commands, chat, screens,
screenshots, world changes and quit, without hand-writing the HTTP calls and the
bearer token.

```powershell
.\scripts\agent-testkit.ps1 -Action install
.\scripts\agent-testkit.ps1 -Action install -DryRun
.\scripts\agent-testkit.ps1 -Action uninstall
.\scripts\agent-testkit.ps1 -Action wait -TimeoutSeconds 180
.\scripts\agent-testkit.ps1 -Action status
.\scripts\agent-testkit.ps1 -Action command -Command "sighmonk selfcheck" -WaitChat "sighmonk selfcheck version="
.\scripts\agent-testkit.ps1 -Action chat -Since 0
.\scripts\agent-testkit.ps1 -Action screen -Screen skills -Category base
.\scripts\agent-testkit.ps1 -Action screenshot -Out .\.agent\skills.png
.\scripts\agent-testkit.ps1 -Action world -Mode new -Name "Agent new"
.\scripts\agent-testkit.ps1 -Action world -Mode load -Name "Agent-smoke"
.\scripts\agent-testkit.ps1 -Action quit
```

- `install` copies the testkit jar into the agent instance `minecraft\mods` (older
  `sighmonk_testkit-*.jar` files are removed) and writes
  `minecraft\config\sighmonk-testkit.toml` with `enabled = true`; the client picks
  both up at the next launch, no `instance.cfg` edit or launcher restart. The jar is
  `-JarPath`, else the newest build in a `sighmonk-mods` clone, else
  `sighmonk_testkit-*.jar` from the latest `sighmonk-mods` GitHub release, else
  the `testkit-jar` artifact of the latest successful `main` CI run
  (`gh run download`).
  The clone is `-ModsRepo`, the `SIGHMONK_MODS` environment variable, or a
  `sighmonk-mods` folder next to the pack clone or its worktree parent. A jar that
  predates the enable-file switch (no `TestkitConfig` class) is refused. `-DryRun`
  prints the changes.
- `uninstall` removes `sighmonk_testkit-*.jar`, `testkit.token` and
  `config\sighmonk-testkit.toml` again, so the instance matches the pack; it also
  accepts `-DryRun`. Both actions only touch the marked agent instance unless
  `-InstancePath` names another one.
- `wait` polls until the listener answers and `/screens` reports `ready: true`
  (title screen or world loaded, no loading overlay). The listener itself comes up
  during mod construction, long before the client is ready. The token file is read
  again on every poll, so `wait` can start right after the launch.
- `status` prints the `/screens` fields: `ready`, `inWorld`, `world`, `screen`,
  `class` and `available` (`none` for null).
- `command` sends `/command` as the local player. `-WaitChat <regex>` records the
  chat cursor first, prints every new chat line and exits 0 on the first match (1
  on the timeout). `chat -Since <index>` prints the retained lines; with `-WaitChat`
  it waits for a match too (lines from `-Since` on count right away).
- `screen -Screen skills [-Category base]` opens the Pufferfish Skills screen;
  `-Screen advancements` opens the advancements screen the game shows (Advancements
  Reloaded when it is installed).
- `screenshot -Out <file>` saves the PNG (default `testkit-screenshot.png` in the
  current folder, parent folders created) and checks the PNG signature.
- `world -Mode new|load -Name <save>` calls `/world/<mode>/<name>` and waits until
  the player is in the world with no loading screen up. A command that blocks the
  server tick, such as `/sighmonk locate`, can stall the switch, see the Pitfalls in
  [agent-testing.md](agent-testing.md#pitfalls).
- `quit` asks the client to stop.
- `-TimeoutSeconds` bounds the `wait` (180 s by default), the `-WaitChat` wait on
  `command` and `chat` (30 s) and the wait after `world` (300 s).
- A refused request or an unreachable listener prints `FAIL <message>` and exits 1;
  `409`/`404` answers show the endpoint error, e.g.
  `FAIL testkit answered HTTP 409: no local player`.

The instance (for `minecraft\testkit.token`) is `-InstancePath`, else the marked
`Foursworn Agent` instance, else the one packwiz instance; `-Token` skips the token
file and `-Port` defaults to 25560. The client has to run with the
`sighmonk_testkit` jar and the enable file written by `-Action install`; the script
needs PowerShell 5.1 or 7.

## [agent-server.ps1](../scripts/agent-server.ps1)

Headless dedicated NeoForge server for agent tests, in the gitignored
`.agent\server\` folder. The NeoForge version comes from `pack.toml`, the server
side of the pack from `packwiz-installer -s server` (client-only mods are
skipped), and RCON stays on loopback with a generated `rcon.password`.

```powershell
.\scripts\agent-server.ps1 -Action provision -DryRun
.\scripts\agent-server.ps1 -Action provision
.\scripts\agent-server.ps1 -Action world -Name smoke -Seed 4242 -Reset
.\scripts\agent-server.ps1 -Action start -TimeoutSeconds 420
.\scripts\agent-server.ps1 -Action command -Command "list"
.\scripts\agent-server.ps1 -Action command -Command "execute in minecraft:the_nether run tp @a 0 80 0"
.\scripts\agent-server.ps1 -Action stop
.\scripts\agent-server.ps1 -Action status
```

- `provision` downloads the NeoForge installer from maven.neoforged.net into
  `.agent\cache\`, installs the server (`neoforge.version` marks the version),
  accepts `eula.txt`, writes `server.properties` (`enable-rcon=true`, `rcon.port`,
  `online-mode=false`, `server-port`, and `view-distance`/`simulation-distance` 6
  when the file is new) and syncs the server-side pack from a temporary
  `packwiz serve` like `sync-instance.ps1`. Reruns are checked incrementally by
  the installer. `-SkipSync` installs only NeoForge and the properties; `-Port`
  and `-RconPort` set the ports written there (25565 and 25575 by default).
- `world -Name <name> [-Seed <seed>] [-Reset]` sets `level-name` and
  `level-seed`; `-Reset` deletes the world folder so the next start generates it
  again. A seed is only read when the world is created.
- `start` writes `user_jvm_args.txt` (`-Xmx<MemoryMB>m`, 4096 by default) and
  launches the installer's `win_args.txt` entry with `nogui`, then waits for
  `Done (` in `logs\latest.log` (`-TimeoutSeconds`, 420 by default). The pid and
  start time are recorded in `agent-server-state.json` inside the server folder
  and `status` checks them against the live process.
- `command` passes `-Command`, `-Commands` and `-WaitFor` to `server-console.ps1`
  with the local port and password, so RCON permission level 4 works without
  `op`; the command's exit code becomes the script's exit code.
- `stop` sends `stop` over RCON, waits for the process (`-TimeoutSeconds`, 120 by
  default) and kills it only when the wait expires.
- `destroy` removes `.agent\server` and refuses a path outside `.agent`; `-DryRun`
  prints what an action would do.

## [agent-profile.ps1](../scripts/agent-profile.ps1) and [agent-world.ps1](../scripts/agent-world.ps1)

Client-side helpers for the marked agent instance.

```powershell
.\scripts\agent-profile.ps1 -Action apply
.\scripts\agent-profile.ps1 -Action restore
.\scripts\agent-world.ps1 -Action adopt -Name smoke -Source .\.agent\server\smoke
.\scripts\agent-world.ps1 -Action list
.\scripts\agent-world.ps1 -Action use -Name smoke
.\scripts\agent-world.ps1 -Action delete -Name smoke
```

`agent-profile.ps1 -Action apply` sets a low-cost `options.txt` in the agent
instance only: `renderDistance` 2, `simulationDistance` 5, fast graphics, minimal
particles, no entity shadows or clouds, `maxFps` 30, no vsync, `mipmapLevels` 0,
`biomeBlendRadius` 0, muted sound and `pauseOnLostFocus:false`. The original file
is kept in `.agent\options.txt.original` until `-Action restore` writes it back.
The script refuses an instance without the marker and a running game, because
Minecraft rewrites `options.txt` on exit. Pack files under `config/` are not
touched.

`agent-world.ps1` keeps prepared worlds in `.agent\worlds\<name>` and copies them
into the agent instance `saves\Agent-<name>` (`-SaveName` overrides the name);
`-Action use` refuses an existing save without `-Force`, `-Action adopt` copies a
world folder (a server world from `.agent\server\<world>` or an existing save)
into the template store, and `-Action list` also shows the `Agent-*` saves of the
agent instance. Open the save from the world list or launch straight into it with
`agent-game.ps1 -Action launch -World "Agent-<name>"`, which runs quick play (see
[agent-game.ps1](#agent-gameps1) for the Remove Reloading Screen setting it needs).

## packwiz commands

Run these from the repository root. `packwiz.exe` lives in the gitignored `tools/`,
so prefix them with `.\tools\` in PowerShell if the folder is not on `PATH`.

```powershell
tools\packwiz.exe refresh
tools\packwiz.exe modrinth add --project-id <project-id> --version-id <version-id> -y
tools\packwiz.exe curseforge add https://www.curseforge.com/minecraft/mc-mods/<slug> -y
tools\packwiz.exe update --all
tools\packwiz.exe remove <name>
tools\packwiz.exe serve --port 8080
```

Pin the exact version that was tested. `update --all` is a pack-wide retest, not a
routine command. After any add, remove or update: `.\scripts\validate.ps1`, then
sync, then launch the instance.

## Continuous integration

[.github/workflows/validate.yml](../.github/workflows/validate.yml) runs on every
push to `main` and on every pull request, on `windows-latest`:

1. `./scripts/validate.ps1` - JSON, mod metadata, the keybind map, skill tree
   structure and the full index, without downloading packwiz.
2. `git ls-files -- '*.jar' '*.mrpack'` must be empty, so a jar cannot slip into
   the repository.

Line endings are pinned in [.gitattributes](../.gitattributes): pack content is
LF, PowerShell is CRLF. The hashes in `index.toml` are computed over the file
bytes, so one line ending everywhere is what keeps a local refresh, a CI runner
and a hosted install in agreement.

## Releases

[.github/workflows/release.yml](../.github/workflows/release.yml) runs on every
push to `main` (and on manual dispatch):

1. `scripts/get-next-version.ps1` computes the next patch from the higher of
   `pack.toml`'s version and the latest `v*` tag: `0.1.0` -> `0.1.1`. When
   `pack.toml` is already ahead of the tags - a hand-written `0.2.0` - the script
   keeps that version instead of adding a patch.
2. `scripts/validate.ps1` checks the pack.
3. `scripts/export-mrpack.ps1 -Version <version>` exports the pack twice,
   filtered by the `side` field: `foursworn-v<version>-client.mrpack` for players
   and `foursworn-v<version>-server.mrpack` for a dedicated server. The version
   is stamped into `modrinth.index.json` and
   `overrides/config/fancymenu/assets/version.txt` of each archive.
4. `scripts/check-mrpack.ps1` compares every exported mod list, including
   `overrides/mods/`, against `mods/*.pw.toml`, checks the stamped version, and
   fails on a missing or extra mod before anything is published.
5. The release is tagged `v<version>` on the commit that triggered the run, and
   both files are attached to a new release with generated notes. The workflow
   never commits to `main`, so the branch history is the PR merges only and the
   tag points at the merge commit.

`main` is protected by a ruleset that requires a pull request and the `validate`
check. The release job only pushes a tag, so it uses the workflow token and needs
no deploy key or bypass actor. Merge a pull request and the release happens by
itself.

`pack.toml` and `config/fancymenu/assets/version.txt` keep the base version in
the source tree; patch bumps live only in the release tag and inside the exported
`.mrpack`. `scripts/validate.ps1` still checks that the two source files agree.

To cut one by hand: Actions -> `release` -> Run workflow. To go to a minor or
major version, set `version` in `pack.toml` and
`config/fancymenu/assets/version.txt` before merging, run `validate.ps1` to
refresh `index.toml`, and the workflow releases exactly that version instead of
adding a patch.

Local export, the same artifacts the workflow builds:

```powershell
New-Item -ItemType Directory -Force dist | Out-Null
$version = .\scripts\get-next-version.ps1
.\scripts\export-mrpack.ps1 -Side client -Version $version -Output "dist\foursworn-v$version-client.mrpack"
.\scripts\export-mrpack.ps1 -Side server -Version $version -Output "dist\foursworn-v$version-server.mrpack"
.\scripts\check-mrpack.ps1 -Side client -Version $version -Path "dist\foursworn-v$version-client.mrpack"
.\scripts\check-mrpack.ps1 -Side server -Version $version -Path "dist\foursworn-v$version-server.mrpack"
```

The script runs `packwiz modrinth export`, drops every file whose `env.client` or
`env.server` is `unsupported` from that export's `modrinth.index.json` (and from
`overrides/` if present), and when `-Version` is given rewrites the archive's
version to that value. With today's metadata that means the client file omits
`netherportalfix` and the server file omits the 60 client-only mods (`sodium`,
`entityculling`, `immediatelyfast`, ...). `check-mrpack.ps1` is the guard that the
exported list still matches the declared `side` of every mod.

Modrinth-hosted mods and the Sighmonk GitHub releases stay as downloads in
`modrinth.index.json`. Three CurseForge-only mods (`alltheleaks`,
`endremastered-eye-config`, `tax-tree-giant`) are bundled under
`overrides/mods/`, because their metadata uses `metadata:curseforge` and the
mrpack download allow-list does not cover CurseForge links. `irons-lib` used to be
in that group; it is published on Modrinth with the same file, so it downloads
from `cdn.modrinth.com` now. Anything bundled must have a licence that permits
redistribution: that is why `cupboard`, `clickable-advancements` and
`cataclysmic-combat` are not in the pack - see [CREDITS.md](../CREDITS.md).
`dist/` and `*.mrpack` are gitignored.

## Troubleshooting

| Symptom | Cause and fix |
| --- | --- |
| `skip packwiz refresh` from validate | `tools\packwiz.exe` is missing - run `.\scripts\get-tools.ps1` |
| `skill trees are out of date` from validate | a file under `config/puffish_skills` changed - run `.\scripts\generate-skill-trees.ps1` |
| `Not a Prism instance folder (no minecraft subfolder)` | `-InstancePath` points at the wrong level; it must be the folder that contains `minecraft/` |
| `packwiz serve did not answer on port <n>` | the port is taken or packwiz exited; reproduce with `tools\packwiz.exe serve --port <n>` in the repository root |
| `java` not found | install JDK 21 or set `JAVA_HOME` for the current shell |
| `packwiz-installer exited with <n>` | usually a stale index or an unreachable mod host - rerun validate, then retry; the installer prints the failing file |
| Skills screen shows "Invalid configuration" | malformed tree; the reason is in the instance's `logs/latest.log`, search for `puffish_skills` |
| A mod is in the Prism folder but not in game | it is not in `mods/`, so it is not part of the pack; add it with packwiz |
| JSON check fails after an edit | a trailing comma or a comment in a `.json` file; these are strict JSON, not JSON5 |
