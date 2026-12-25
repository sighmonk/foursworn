# Foursworn

*Four sworn. One reborn.*

[![validate](https://github.com/sighmonk/foursworn/actions/workflows/validate.yml/badge.svg)](https://github.com/sighmonk/foursworn/actions/workflows/validate.yml)
[![release](https://img.shields.io/github/v/release/sighmonk/foursworn?label=release)](https://github.com/sighmonk/foursworn/releases)

Foursworn is a Minecraft 1.21.1 modpack on NeoForge 21.1.268: RPG classes driven
by Pufferfish's Skills, a sixteen-boss eye hunt that gates the End, four
apocalypse bosses that stand between the first dragon and the Ender Dragon
Reborn, custom Sighmonk mods, Iron's Spells 'n Spellbooks, L_Ender's Cataclysm,
Create and a full world generation set.

> **Work in progress.** The four apocalypse bosses and the Ender Dragon Reborn
> final fight are playable but unfinished: borrowed models, the remaining boss
> bars still being reworked, and the fight's phases still being tuned. Boss ids, the Dragon
> Crystal ritual and the tier scaling are stable. Current state:
> [#332](https://github.com/sighmonk/foursworn/issues/332); details in
> [docs/bosses.md](docs/bosses.md).

**Playtest builds** keep the five unfinished encounters out of the pack: the
custom apocalypse bosses and the custom Ender Dragon Reborn are staged in `wip/`.
The endgame ritual still works - its four crystals are crafted from Cataclysm
endgame trophies and it raises a real EDF Ender Dragon that grows stronger with
every kill. See [docs/playtest.md](docs/playtest.md) for the recipes, the tier
table, the operator commands, the co-op kill credit and the switch back.

## What is in the pack

- **Fourteen skill trees.** One base tree, one dragon tree, four classes (Summoner,
  Ranger, Melee, Arcanist) and eight subclasses, defined as data in Pufferfish's
  Skills v3. Stats come from advancement progress, while class and subclass trees
  are bought with Draconic Legacy points earned by killing dragons, so every tree
  is eventually reachable.
- **A sixteen-boss eye hunt.** Twelve different End Remastered eyes open the End,
  the first dragon sits at roughly two-thirds of the route, and four apocalypse
  bosses guard the Dragon Crystal ritual that brings back a custom **Ender Dragon
  Reborn** as the final fight. Every eye boss has its own arena - the Wither's is
  the underground Wither Mausoleum - and `/sighmonk locate` finds all sixteen.
- **Custom content.** Sighmonk Core, Spells, Summons and End add summons, spells,
  the dragon ritual and the boss progression on top of Iron's Spells and
  L_Ender's Cataclysm.
- **Quests.** Odyssey Quests walks a new player from the first night to the
  post-dragon content, and doubles as the source of Adventurer skill points.
- **World generation.** Terralith, Tectonic, Incendium, Nullscape, Structory,
  Structory: Towers, Tax' Tree Giant and the YUNG's structure overhauls.
- **Performance.** Sodium, Iris, Distant Horizons, Lithium, ModernFix,
  FerriteCore, EntityCulling, ImmediatelyFast and AllTheLeaks, with the pins and
  the exceptions documented in [docs/performance.md](docs/performance.md).

## Screenshots

Gameplay screenshots are still being collected - tracked in
[#142](https://github.com/sighmonk/foursworn/issues/142).

## Requirements

| | |
| --- | --- |
| Minecraft | 1.21.1, Java Edition with a Microsoft account |
| Loader | NeoForge 21.1.268, installed by the pack |
| Java | 21, 64-bit (Temurin is the safe pick) |
| Memory | 6 GB assigned to the instance |
| Disk | roughly 3 GB free after the first launch |
| Mods | 264 on the client, 219 on a dedicated server |

## Install

1. Download `foursworn-vX.Y.Z-client.mrpack` from
   [Releases](https://github.com/sighmonk/foursworn/releases).
2. Prism Launcher: **Add Instance** -> **Import from file** -> pick the
   `.mrpack` -> **OK**.
3. Set the instance memory to at least 6144 MiB and launch.
4. Play a **new world**: Terralith, Tectonic, Incendium and Nullscape only shape
   terrain that has not been generated yet.

Modrinth App, MultiMC and ATLauncher import the same file. The whole walkthrough,
including the dedicated server, is in [docs/install.md](docs/install.md).

## If the game runs badly

The pack is CPU-bound, not GPU-bound: world generation and chunk storage cost more
than the frames do, and the first minutes of a new world are the expensive ones.
[docs/performance.md](docs/performance.md) explains the memory budget and which log
lines are noise. These are the settings a player can change without touching the mod
list.

1. **Give the instance 8 GB of heap and stop there.** Prism Launcher: *Edit instance
   -> Settings -> Memory*. 8 GB is the size this page and the instance are tuned for;
   6 GB is the floor from the requirements table, and more than 10 GB does not speed up
   chunk generation, it only makes each collection longer. The instance deliberately
   runs the JVM default G1 collector with no extra flags, and Distant Horizons' G1
   recommendation is suppressed to match - see the
   [budget notes](docs/performance.md#budget).
2. **Lower the render distance before a long flight.** Distant Horizons keeps drawing
   the terrain past the vanilla distance, so dropping to 8 chunks while flying costs
   less than it looks; 12 on foot is a sensible split.
3. **Give a new world ten minutes.** Terralith, Tectonic and Chunksmith generate and
   cache terrain once, and the first LOD passes are the slow part. That is not a leak -
   see [what a fresh world costs](docs/performance.md#what-a-fresh-world-costs).
4. **Do not add a second LOD or pregeneration mod.** Distant Horizons and Chunksmith
   each keep their own chunk store and both are already installed - see
   [what they hold](docs/performance.md#what-distant-horizons-and-chunksmith-hold).
5. **Shaders are optional and off by default.** Iris ships with Complementary
   Reimagined selected; `F7` (or **Shader Packs**) turns it on, and the pack is
   tuned to run without it. Distant Horizons is also installed with LOD rendering
   off; enable it from its settings button in **Video Settings** only if your
   hardware handles it. The remaining
   [practical steps](docs/performance.md#practical-steps) stack on top of this list.
6. **Report it with data.** Send `logs/latest.log` from the affected session and, for a
   stutter, `/spark profiler start`, wait 30 s, `/spark profiler stop`. A report without
   a log cannot be triaged, and the most common warnings in that log are already
   explained under [known third-party
   noise](docs/performance.md#known-third-party-noise).

## Controls

The pack ships its own keybind layout through Default Options, so a fresh instance
starts with these; `/defaultoptions load` brings them back after a reset.

| Key | Action |
| --- | --- |
| `K` | Skills screen |
| `J` | Quest book |
| `R` | Spell wheel |
| `Mouse 4` | Cast the selected spell |
| `C`, `Shift+C`, `Alt+C`, `Ctrl+C` | Cataclysm ability, boots, chestplate, helmet |
| `G` | Curios menu |
| `V` | Summon orders (sighmonk's Summons) |
| `Z` | Quick stack into nearby containers |
| `M`, `B` | World map, new waypoint |
| `F7`, `F8`, `F9` | Toggle shaders, reload shaders, shader packs |

[Open the interactive
keyboard](https://raw.githack.com/sighmonk/foursworn/main/docs/keybinds.html) to click
through every binding, including the modifiers, or read [the full binding
table](docs/keybinds.md). Both are generated from `config/defaultoptions/options.txt`,
so they cannot drift from the pack.

## Skill trees

Foursworn has fourteen Pufferfish's Skills trees: **Adventurer** stats, the **Draconic
Legacy** gate tree, four classes and eight subclasses. Press `K` in game, or open the
rendered page:

**[Open the skill
trees](https://raw.githack.com/sighmonk/foursworn/main/docs/skills.html)** - one tab per
category, an **All trees** view, and a hover card with cost, rewards and exclusions for
every node.

- **Adventurer** starts with one point and grows from quest tokens, two per point quest.
  Its capstone, *Choose Your Path*, hands over the first Dragon point.
- **Classes** (Melee, Ranger, Summoner, Arcanist) cost one dragon point to open and are
  then funded by the same tokens. Each is a branch network - offence, defence and
  sustain or mobility - ending in a branch capstone.
- **Subclasses** are picked at the end of a class tree, cost nothing to open, and add a
  third identity on top of the class. The second subclass of a class unlocks through the
  Draconic Legacy training gate.

Points, limits, the branch map and the respec item are documented in
[docs/progression.md](docs/progression.md); the quest side is in
[docs/quests.md](docs/quests.md).

Both pages are generated and committed as plain HTML, with every style, script and data
row inlined. The links above serve them straight out of this repository through
`raw.githack.com`, which sends the HTML content type, so they render in the browser with
no hosting, no build step and no third-party account. A relative link would not do: on
GitHub a `.html` file always opens as source. Because those URLs point at `main`, a page
that was just merged can trail the commit until the CDN cache expires - open the file from
a clone when you need the exact bytes. The tables in [docs/keybinds.md](docs/keybinds.md)
and [docs/progression.md](docs/progression.md) cover the same content as text.

## Repository

This repository is the packwiz source of truth, not a copy of a launcher
instance: `pack.toml`, `mods/*.pw.toml`, `config/`, `kubejs/` and `index.toml`
are what a release is built from.

- [AGENTS.md](AGENTS.md) - layout, commands and content rules.
- [docs/](docs/README.md) - install, pack composition, configs, quests,
  progression, bosses, performance and tooling.

A change goes through an issue, a branch and a pull request; CI runs the same
validation locally available as `.\scripts\validate.ps1`. Merging to `main`
publishes the next patch release.

## Licence and credits

The files authored for this pack - configs, quests, skill trees, KubeJS scripts,
tooling and documentation - are licensed under
[CC BY-NC-SA 4.0](LICENSE). The mods keep their own licences; every author and
licence is listed in [CREDITS.md](CREDITS.md).

Minecraft is a trademark of Mojang Studios. This pack is not affiliated with,
endorsed by or sponsored by Mojang Studios or Microsoft.
