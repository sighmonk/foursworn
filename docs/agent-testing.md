# Agent test loop

How an agent runs the pack and checks a change without a human clicking in Prism.
The scripts live in [scripts/](../scripts) and are documented one by one in
[tooling.md](tooling.md); this page is the loop that ties them together and the
line between what a headless run can prove and what still needs the game window.

Everything here works in the gitignored `.agent/` workspace and on the marked
`Foursworn Agent` Prism instance. The player's instance has no `.foursworn-agent`
marker and the scripts refuse it.

## One-time setup

```powershell
.\scripts\get-tools.ps1
.\scripts\agent-game.ps1 -Action provision
.\scripts\agent-profile.ps1 -Action apply
.\scripts\agent-server.ps1 -Action provision
```

- `agent-game.ps1 -Action provision` creates
  `%APPDATA%\PrismLauncher\instances\Foursworn Agent` from the donor packwiz
  instance's `mmc-pack.json` and `instance.cfg` and syncs the pack into it. A Prism
  launcher that is already open rescans the instances folder and discovers the new
  instance; a launcher started before the folder existed has to be restarted.
- `agent-profile.ps1 -Action apply` sets the low-cost `options.txt` (render
  distance 2, simulation distance 5, fast graphics, 30 fps, muted,
  `pauseOnLostFocus:false`). `-Action restore` writes the saved original back.
- `agent-server.ps1 -Action provision` installs NeoForge from the `pack.toml` pin
  and the server side of the pack into `.agent\server`, with RCON on loopback and a
  generated `rcon.password`. The first run downloads the installer and the server
  mods; a rerun is incremental.

`.agent/` (state, server, world templates, the options backup) is excluded by
`.gitignore` and `.packwizignore` and must never be committed.

## Client runs

When a check needs the real client:

```powershell
.\scripts\agent-game.ps1 -Action launch -Offline Agent -WaitFor "Sound engine started" -TimeoutSeconds 240
.\scripts\agent-log.ps1 -Summary
.\scripts\agent-log.ps1 -Chat
.\scripts\agent-game.ps1 -Action stop
```

To land in a prepared save instead of the main menu:

```powershell
.\scripts\agent-game.ps1 -Action launch -World "Agent-smoke" -Offline Agent -WaitFor "joined the game" -TimeoutSeconds 300
```

- `launch` starts the instance through the Prism CLI. `-Offline <name>` adds
  `-o <name>`: the client starts without a Microsoft session, named `<name>` with
  the configured account's UUID; without it Prism uses its configured profile
  (`-Profile <name>` picks one). An offline launch is for title-screen and log
  checks: in a world the player is not the singleplayer owner, so local commands
  have no operator rights and `Save and Quit to Title` hangs. World sessions belong
  to the configured profile; `agent-testkit.ps1` `world` and `quit` also work
  offline because it halts the integrated server itself
  ([#558](https://github.com/sighmonk/foursworn/issues/558)).
- `-WaitFor` waits on lines the new run writes to `logs/latest.log`:
  `Sound engine started` is the main menu (about two minutes from `launch` on this
  pack), `Stopping!` is a clean exit. `agent-game.ps1` exits `1` on the timeout or
  when the game dies first, printing the last `ERROR`/`FATAL` lines.
- `agent-log.ps1` reads the same log while the game runs: `-Summary` groups
  WARN/ERROR/FATAL with the documented noise separated, `-Chat` prints command and
  chat output, `-Spark` lists spark links from `activity.json` and the log, and
  `-Wait <regex>` blocks until a line shows up.
- `-World <save>` launches into a save through Prism quick play (`-w`). Quick play
  needs Remove Reloading Screen's `hideOverlays = "RELOADING"` in the agent instance
  `config\rrls.toml`: with the mod's default `ALL` the title screen appears before
  mod loading finishes and the world starts too early (see
  [performance.md](performance.md#remove-reloading-screen-and-quick-play)). The
  script sets the value before a `-World` launch and leaves it in place; the initial
  loading screen is then shown on later launches too.

## Headless server runs

World generation, commands, RCON, `/spark` and server-side logic need no client:

```powershell
.\scripts\agent-server.ps1 -Action world -Name smoke -Seed 4242 -Reset
.\scripts\agent-server.ps1 -Action start -TimeoutSeconds 480
.\scripts\agent-server.ps1 -Action command -Command "list"
.\scripts\agent-server.ps1 -Action command -Command "execute in minecraft:the_nether run time query gametime"
.\scripts\agent-server.ps1 -Action command -Command "spark profiler start --timeout 15"
.\scripts\agent-log.ps1 -Wait "spark\.lucko\.me/" -LogPath .\.agent\server\logs\latest.log
.\scripts\agent-server.ps1 -Action status
.\scripts\agent-server.ps1 -Action stop
```

- The first `start` of a new world generates spawn chunks: about four minutes to
  `Done (` on this machine, more when the disk or CPU is busy. Reuse the world
  (no `-Reset`) for the next run.
- RCON runs at permission level 4, so `/sighmonk playtest ...`, `/boss validate`,
  `/execute in ...`, `/spark` and vanilla commands work without `op`.
- Spark answers asynchronously: `spark profiler start --timeout 15` returns at once
  and the profile uploads itself when the timeout expires. The link lands in the
  server log and `config\spark\activity.json`; wait for it with
  `agent-log.ps1 -Wait "spark\.lucko\.me/" -LogPath ...` (only new lines are
  matched) or list known links with `agent-log.ps1 -Spark -LogPath ...`.
- The server log carries the pack's documented noise plus the Chunksmith banner
  about Distant Horizons on the same server (both mods are in the server-side pack);
  `agent-log.ps1 -Summary` lists them as ERROR/WARN groups, they are not caused by
  the test.

## World templates

```powershell
.\scripts\agent-world.ps1 -Action adopt -Name smoke -Source .\.agent\server\smoke
.\scripts\agent-world.ps1 -Action list
.\scripts\agent-world.ps1 -Action use -Name smoke
.\scripts\agent-world.ps1 -Action delete -Name smoke
```

Templates live in `.agent\worlds\<name>` as complete world folders and `use` copies
one into the agent instance `saves\Agent-<name>` (`-SaveName` overrides the name,
`-Force` replaces an existing save). Adopting the world the headless server
generated gives the client a world with a known seed and generated spawn without
waiting for generation in the client; open it from the world list.

## What a run can prove, what needs the client

| Check | Needs |
| --- | --- |
| Config, data pack, KubeJS and mod load errors | `agent-log.ps1 -Summary` on the client or server log |
| Worldgen, structure placement, `/sighmonk locate` | headless server |
| Operator and playtest commands, `/boss validate` | headless server over RCON |
| Quests, advancements, recipes and structure data | headless server log and commands |
| Server tick behaviour, `Can't keep up`, spark profile | headless server and the spark link |
| Rendering, Sodium/Iris, model and texture warnings, keybinds | client log only |
| Skills screen renders without "Invalid configuration" | client with `sighmonk-testkit` (`POST /screen/skills`, then `GET /screens` and `GET /screenshot`) |
| FancyMenu title screen, menus and buttons | client with `sighmonk-testkit` screenshot; clicking still needs a human |
| Singleplayer-only behaviour (integrated server, LAN) | client with `sighmonk-testkit` (`POST /world new\|load`, `POST /command`, `GET /chat`) |

The [playtest checklist](playtest.md#040-smoke-test) splits the same way: the items
that are commands or world state (operator commands, the End gate, quest and reward
state, worldgen checks with `/execute in` and `/tp`, spark profiles) can be driven
with `agent-server.ps1`; the items that open a screen or need a running singleplayer
client can be driven with [sighmonk-testkit](#client-testkit) below, while checking
what is drawn and clicking menus stays manual.

## Pitfalls

- One client at a time: the game wants about 8 GB of heap; do not run the agent
  instance next to the player's game.
- The first game run rewrites some shipped config files (Xaero, C2ME, FML, Distant
  Horizons, ...). `check-instance.ps1` then reports them as drift and a plain
  `sync-instance.ps1` does not restore them because their pack hash is unchanged.
  Delete the files it lists and run `sync-instance.ps1` again.
- After pulling `main`, sync the agent instance before testing:
  `.\scripts\sync-instance.ps1 -InstancePath "$env:APPDATA\PrismLauncher\instances\Foursworn Agent"`.
- `-Wait`, `-WaitFor`, `-Since` and `-Until` take regular expressions; escape `[` and
  `(` or use plain text.
- A Prism launcher that is already open keeps the instance settings it loaded when
  it discovered the instance and writes them back over `instance.cfg` on launch.
  A `JvmArgs` edit made under a running launcher is overwritten on the next launch;
  the testkit does not need `JvmArgs` any more, its switch is the
  `config\sighmonk-testkit.toml` enable file written by
  `agent-testkit.ps1 -Action install`.
- `POST /world load` and `new` wait for a server tick to finish: `Minecraft.disconnect`
  ticks the client until the world is unloaded. `/sighmonk locate` runs eight
  blocking structure searches on the server thread and can hold that tick for
  minutes while it generates land. Wait until all its chat lines have arrived
  before changing worlds; otherwise the request stalls and answers
  `504 client did not answer within 240s` while the client stays in the disconnect.
- `rcon.password`, the spark links and the state files stay in `.agent\`; never
  print the password or commit the folder.

## Client testkit

The dev-only `sighmonk-testkit` module in
[sighmonk/sighmonk-mods](https://github.com/sighmonk/sighmonk-mods) lets a script
drive the running client: send a command as the local player, read chat, open a
screen, take a screenshot, create or load a world and quit. It is never published;
GameTests in that repository cover the mod code headlessly.

- `.\scripts\agent-testkit.ps1 -Action install` copies the testkit jar into the
  agent instance `minecraft\mods` and writes `minecraft\config\sighmonk-testkit.toml`
  with `enabled = true`; the client picks both up at the next launch. The jar is
  the newest build in a local `sighmonk-mods` clone (`-ModsRepo` or
  `SIGHMONK_MODS`), else `sighmonk_testkit-*.jar` from the latest `sighmonk-mods`
  GitHub release, else the `testkit-jar` artifact of the latest successful
  `main` CI run in that repository (`gh run download`), else `-JarPath <jar>`. The
  mods repository's `scripts/launch-pack.ps1 -Module sighmonk-testkit` builds and
  copies the jar too, for a quick dev loop. `-Action uninstall` removes the jar,
  the enable file and the token file again and `check-instance.ps1` lists a present
  jar as an agent extra rather than drift. Without the enable file (or
  `-Dsighmonk.testkit=true` on the game JVM, which overrides it) the mod logs
  `HTTP control is disabled` and opens no listener.
- The listener binds `127.0.0.1:25560` only (override with `port` in the enable file
  or `-Dsighmonk.testkit.port=...`), never a LAN address. Every request needs a token:
  `Authorization: Bearer <token>` or `X-Testkit-Token: <token>`. The token is
  generated on start into `minecraft\testkit.token` inside the agent instance; put
  `token = "..."` in the enable file or pass `-Dsighmonk.testkit.token=...` to fix
  it; never print or commit it.
- Endpoints, all JSON unless noted:

| Method and path | Use |
| --- | --- |
| `GET /health` | Liveness and the mod id. |
| `POST /command` | Plain command text (leading `/` optional) or `{"command":"..."}`; runs as the local player, `409` until a world is loaded. |
| `GET /chat?since=N` | Received chat lines with `index`, `text` and `system`; `?since=` returns only newer lines. |
| `GET /screens` | `current`, `currentClass`, `available`, `inWorld`, `ready` and `world`; wait for `ready:true` before changing worlds. `current` is `advancements` for Advancements Reloaded's screen too. |
| `POST /screen/skills` | Opens the Pufferfish Skills screen (`?category=base` or `/screen/skills/base` picks a category). |
| `POST /screen/advancements` | Opens the advancements screen the game shows: Advancements Reloaded's `AdvancementReloadedScreen` when that mod is installed, the vanilla `AdvancementsScreen` otherwise. |
| `GET /screenshot` | `image/png` of the current frame. |
| `POST /world new\|load <name>` | `new` creates a save and refuses an existing one; `load` opens an existing save. Also `/world/new/<name>`, `/world/load/<name>` or JSON `{"action":"new","name":"..."}`. |
| `POST /quit` | Stops the client cleanly. |

`scripts\agent-testkit.ps1` wraps these endpoints with the instance token, the chat
cursor and the readiness waits; [tooling.md](tooling.md#agent-testkitps1) has every
flag:

```powershell
.\scripts\agent-testkit.ps1 -Action install
.\scripts\agent-testkit.ps1 -Action wait -TimeoutSeconds 240
.\scripts\agent-testkit.ps1 -Action status
.\scripts\agent-testkit.ps1 -Action world -Mode load -Name "Agent-smoke"
.\scripts\agent-testkit.ps1 -Action command -Command "sighmonk selfcheck" -WaitChat "sighmonk selfcheck version="
.\scripts\agent-testkit.ps1 -Action screen -Screen skills -Category base
.\scripts\agent-testkit.ps1 -Action screenshot -Out .\.agent\skills.png
.\scripts\agent-testkit.ps1 -Action quit
.\scripts\agent-testkit.ps1 -Action uninstall
```

For raw calls the token is `minecraft\testkit.token` in the agent instance, sent as
`Authorization: Bearer <token>`.

The full endpoint contract is in
[sighmonk/sighmonk-mods AGENTS.md](https://github.com/sighmonk/sighmonk-mods/blob/main/AGENTS.md#agent-tooling).
