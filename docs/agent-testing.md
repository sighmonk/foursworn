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

- `launch` starts the instance through the Prism CLI. `-Offline <name>` uses an
  offline account and needs no Microsoft login; without it Prism uses its configured
  profile (`-Profile <name>` picks one).
- `-WaitFor` waits on lines the new run writes to `logs/latest.log`:
  `Sound engine started` is the main menu (about two minutes from `launch` on this
  pack), `Stopping!` is a clean exit. `agent-game.ps1` exits `1` on the timeout or
  when the game dies first, printing the last `ERROR`/`FATAL` lines.
- `agent-log.ps1` reads the same log while the game runs: `-Summary` groups
  WARN/ERROR/FATAL with the documented noise separated, `-Chat` prints command and
  chat output, `-Spark` lists spark links from `activity.json` and the log, and
  `-Wait <regex>` blocks until a line shows up.
- Do not use `-World` (Prism `-w`, quick play): the integrated server crashes on
  world start with `Cannot get config value before config is loaded` from Iron's
  Spellbooks, see [#545](https://github.com/sighmonk/foursworn/issues/545). Open the
  world from the world list.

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
| Skills screen renders without "Invalid configuration" | client, screen has to be opened |
| FancyMenu title screen, menus and buttons | client, screen has to be opened |
| Singleplayer-only behaviour (integrated server, LAN) | client, world has to be opened |

The [playtest checklist](playtest.md#040-smoke-test) splits the same way: the items
that are commands or world state (operator commands, the End gate, quest and reward
state, worldgen checks with `/execute in` and `/tp`, spark profiles) can be driven
with `agent-server.ps1`; every item that says "open the skills screen", "check the
title screen" or "shrink the window" stays manual until the client can be commanded
(see below).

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
- `rcon.password`, the spark links and the state files stay in `.agent\`; never
  print the password or commit the folder.

## Later

`sighmonk-testkit` ([sighmonk/sighmonk-mods#223](https://github.com/sighmonk/sighmonk-mods/issues/223))
is a dev-only mod that will let a script send commands to the running client, open
screens and take screenshots, closing the gap for the screen and singleplayer
checks; GameTests in that repository cover the mod code headlessly.
