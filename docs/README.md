# Foursworn documentation

This repository is the packwiz source of truth for the **Foursworn** Minecraft
modpack: Minecraft 1.21.1 on NeoForge, an RPG progression pack where classes are
defined as data in `config/puffish_skills` (base tree, dragon tree, four classes,
eight subclasses).

The GitHub repository is the control plane. The Prism Launcher instance is only a
build target: it is overwritten by the sync script and never edited as the source.

## How a change reaches a player

1. Edit the source here: `pack.toml`, `mods/*.pw.toml`, or files under `config/`.
2. Run `.\scripts\validate.ps1` - it parses every JSON file, checks mod metadata,
   and regenerates `index.toml` with `packwiz refresh`.
3. Run `.\scripts\sync-instance.ps1` - it serves the pack from this folder and
   installs it into the Prism instance.

Changes land through a pull request (issue, branch, commits, push, PR, merge),
and CI reruns the validation on it. Anything not listed in `index.toml` never
reaches a player.

## Contents

- [install.md](install.md) - how a player installs the pack.
- [playtest.md](playtest.md) - the friends playtest build: disabled WIP content,
  LAN and dedicated-server setup, the operator commands, the test checklist and
  how to report a bug.
- [modpack.md](modpack.md) - pins, shipped versus local files, and what each mod
  in the pack is for.
- [config.md](config.md) - day length, death rules, terrain height, map and Jade
  fairness, load chatter, villager names: every behavioural file the pack ships.
- [keybinds.md](keybinds.md) - generated keyboard map of every non-vanilla binding
  in `config/defaultoptions/keybindings.txt`, plus an interactive HTML view at
  [raw.githack.com/.../docs/keybinds.html](https://raw.githack.com/sighmonk/foursworn/main/docs/keybinds.html).
- [quests.md](quests.md) - the quest outline: chapters, ids, objectives, rewards.
- [progression.md](progression.md) - the Pufferfish Skills v3 trees, the Draconic
  Legacy point economy, their file format, and the rules for adding or changing
  skills, plus the generated [skill tree page on
  raw.githack](https://raw.githack.com/sighmonk/foursworn/main/docs/skills.html).
- [bosses.md](bosses.md) - the sixteen-boss eye route, the 12-eye End gate, the
  four apocalypse bosses and the Dragon Crystal ritual that brings back the dragon.
- [boss-arenas.md](boss-arenas.md) - the structure or arena for every eye boss,
  the Wither Mausoleum, the range tuning and the locator.
- [boss-models.md](boss-models.md) - the licence search for bespoke boss models:
  what exists, what needs the author's permission, and which route each boss takes.
- [worldgen.md](worldgen.md) - every structure set the pack loads, the cross-mod
  biome clashes, the Sparse Structures overrides and the density budget per ring.
- [performance.md](performance.md) - memory budget, what a fresh world costs,
  Distant Horizons and Chunksmith chunk counts, how to read AllTheLeaks, and the
  third-party log lines that are safe to ignore.
- [tooling.md](tooling.md) - what each script does, packwiz commands for adding
  and bumping mods, and troubleshooting.
- [agent-testing.md](agent-testing.md) - the agent test loop: the marked
  `Foursworn Agent` Prism instance, the headless server, log tools, world
  templates, and what still needs the game window.
- [join-disconnect.md](join-disconnect.md) - "connection lost" on world join: the
  runbook, the `scripts/payload-probe.ps1` probe that names the sending mod, the
  Heracles quest-sync case, and the dead ends worth skipping. Start here when a join
  fails with `custom_payload ... found N bytes extra`.

Repository-wide rules live in [AGENTS.md](../AGENTS.md). This folder only carries
the detail that does not belong in the root file.

The pack's own files are licensed under [CC BY-NC-SA 4.0](../LICENSE); the mods
keep their licences, listed with their authors in [CREDITS.md](../CREDITS.md).
