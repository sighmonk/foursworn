# Playtest build

This page is for the friends playtest of Foursworn. It explains what is disabled,
how to install the pack, what to test and how to report a bug. The pack itself is
the same as the normal release except for the staged work in progress listed below.

## What this build changes

The unfinished custom endgame is staged in `wip/`, but the ritual still works with
a different final boss:

- the four custom apocalypse bosses (`sighmonk_apocalypse_red`, `_green`, `_blue`
  and `_purple`), their sigils, their separate summon items and their cores are
  **not shipped**;
- the custom **Ender Dragon Reborn** (`sighmonk_ender_dragon_reborn`) is **not
  shipped**; the four-crystal ritual instead raises a **real, buffed Ender
  Dragon** (EDF Remastered) whose health, damage, size and speed grow with every
  kill;
- the four Dragon Crystals are crafted from **Cataclysm endgame trophies**;
- the quests `bosses_ritual`, `bosses_final_dragon` and
  `bosses_final_dragon_repeat` are back, built for the trophy route and shared
  kill credit;
- vanilla end-crystal dragon respawn is **blocked** during the playtest;
- the Boss Checklist entry for the custom fights stays out.

The natural versions of the old apocalypse mobs still exist as normal mod content:
Echo of Tyros from Iron's Spells, Lord Pumpkinhead from Born in Chaos, Void
Blossom from BOMD and Ender Guardian from Cataclysm.

## The endgame ritual

Craft one crystal per colour. Each recipe is seven glass, the matching trophy and
an Eye of Ender:

| Colour | Boss | Trophy |
| --- | --- | --- |
| Red | Ignis, Soul Black Smith | Ignitium Ingot |
| Green | Maledictus, Frosted Prison | Cursium Ingot |
| Blue | Scylla, Acropolis | Essence of the Storm |
| Purple | Ender Guardian, Ruined Citadel | Gauntlet of Guard |

Place the four colours on the four bedrock pedestals of the Better End Island
tower. The ritual closes the portal, raises the towers and summons the dragon. The
portal stays closed for the whole fight so nobody can leave the island, and returns
the moment the tagged dragon dies, despawns or the server restarts with no dragon
left. A restart in the middle of the fight keeps it closed because the dragon and
the saved portal blocks both persist.

Each dragon has a tier. Tier 1 starts at 750 HP and vanilla contact damage; every
kill raises the next one:

| Tier | HP | Damage | Size |
| --- | --- | --- | --- |
| 1 | 750 | 1.00x | 1.00x |
| 4 | 1425 | 1.36x | 1.15x |
| 8 | 2325 | 1.84x | 1.35x |
| 12 | 3225 | 2.32x | 1.55x |

The tier is stored in the world and survives a restart. `/sighmonk playtest
reset-dragon` puts it back to 1.

A dragon summoned by command never joins `EndDragonFight`, so it gets no vanilla
boss bar and EDF's datapack never engages it at full health. The playtest script
therefore keeps its own `Ender Dragon [Tier N]` bar in sync with the dragon and
leaves it one point below max health, which is what tells EDF to start its attack
timer. The bar is removed when the fight ends and reattached after a restart if the
dragon is still alive. The `sighmonk-quiet-load` datapack only strips EDF's chat
lines; it keeps the scoreboard objectives and config setup the EDF attacks need.
Leaving and rejoining mid-fight keeps both the bar and the closed portal.

Every player within 64 blocks of the kill gets quest credit for the dragon and
for the four trophies, no killing blow needed. The same is true for the sixteen
eye bosses and the first dragon (128 blocks), so a Summoner whose summons land
the last hit still counts.

## Points from quests

The pack has 88 one-time quests worth 176 skill tokens, plus the repeatable
Reborn bounty (4 skill tokens and 1 dragon token per kill). A full path is the
Adventurer tree 28, one class 23 and one subclass 29: **80 skill points and one
dragon point**. Two full paths need **132 skill points and two dragon points**.
Every tree needs 352 skill points and 8 dragon points.

One path is complete by the end of Beneath the Stone, two by the end of Bosses
plus one extra Reborn kill. The `/sighmonk playtest tokens` command is only a
shortcut for testing multiple builds, not the intended source.

## Use a fresh instance and a new world

This is not optional:

- world generation (Terralith, Tectonic, Incendium, Nullscape) only shapes chunks
  that have not been generated yet;
- the pack no longer ships the WIP boss and quest files, but `packwiz-installer`
  does not delete files that were removed from the pack. A previously synced
  instance can still have them on disk;
- an old `config/regions_unexplored/common.json` with `config_version: 1` makes
  Regions Unexplored 0.6.3 throw during mod loading. The pack ships version 2;
  delete the instance copy (or use a fresh instance) rather than carrying it over;
- the removed KubeJS items do not exist in this build, so an old save can contain
  dead stacks.

Install the client `.mrpack` into a new Prism Launcher instance and create a new
world. Do not reuse an old instance or an old save for the playtest.

## Requirements

| | |
| --- | --- |
| Minecraft | 1.21.1, NeoForge 21.1.268, Java 21 |
| Memory | 6144 MiB minimum, 8192 MiB recommended |
| Disk | about 3 GB free after the first launch |
| Network | the same pack version on every player |

The first launch and the first ten minutes of a new world are the expensive part.
See [performance.md](performance.md) for the memory budget and the log lines that
are not bugs.

## Playing together

### LAN (one player hosts)

1. The host launches the client pack, creates the world and runs **Open to LAN**.
2. Every other player imports the same client `.mrpack` and joins the host's
   address and port.
3. The host is the only player with operator permissions by default. Run the
   playtest commands there, or grant them with `/op <player>` if the group needs
   them on another account.
4. If Simple Voice Chat is used, allow UDP `24454` through the host firewall.

### Dedicated server

1. Download `foursworn-vX.Y.Z-server.mrpack` from the release and follow the
   dedicated server steps in [install.md](install.md#dedicated-server).
2. Use Java 21, NeoForge 21.1.268 and at least 4 GB of RAM; open TCP `25565` and
   UDP `24454` for voice chat.
3. Set `online-mode=true` and a whitelist in `server.properties`.
4. Give the testers operator permissions only if they need the playtest commands.

#### RCON console

`scripts\server-console.ps1` sends commands to the running server over RCON and
prints the response, so server-side checks do not need a client join. It never
starts or stops the server.

Enable RCON in the server's `server.properties` and restart it:

```properties
enable-rcon=true
rcon.port=25575
rcon.password=<a long random secret>
```

RCON is unencrypted TCP with a shared password. Keep `rcon.port` closed on the
public firewall and reach it through loopback or a tunnel. Never commit
`server.properties` or the password to the repository.

Set the password in the shell environment (or pass `-Password`) and run a command:

```powershell
$env:FOURSWORN_RCON_PASSWORD = '<the rcon.password value>'
.\scripts\server-console.ps1 -Command "list"
.\scripts\server-console.ps1 -Command "kubejs reload" -WaitFor "reload"
.\scripts\server-console.ps1 -Commands .\smoke-commands.txt
```

Host and port default to `127.0.0.1:25575` and can be overridden with
`FOURSWORN_RCON_HOST`, `FOURSWORN_RCON_PORT` or `-Server`/`-Port`. The commands
file has one command per line; `#` lines and blank lines are ignored:

```text
kubejs reload
boss validate
list
```

`-WaitFor <regex>` repeats `-Command` every 500 ms until the response matches the
regex, up to `-TimeoutSeconds` (30 by default), and exits `1` on timeout. RCON
uses permission level 4, so playtest operator commands work without `/op`.

Do not add client-only mods to the server and do not change the pack version per
player. YDM's Weapon Master and Loot Journal are in the server pack (`side = "both"`)
because their payload channels must exist on the server; without them NeoForge
rejects the client during configuration (#573). `Better Compatibility Checker`
compares the pack version on join, so every player and the server need the same
release.

## Operator commands

These commands are playtest helpers and require permission level 2:

| Command | Effect |
| --- | --- |
| `/sighmonk playtest tokens` | 180 `sighmonk_tokens:skill_token` and 8 `sighmonk_tokens:dragon_token` |
| `/sighmonk playtest eyes` | one of every End Remastered eye |
| `/sighmonk playtest reset-dragon` | sets the next ritual back to tier 1 |
| `/sighmonk locate` | coordinates of the sixteen eye-boss structures |
| `/boss validate` | validates the loaded Fiw Bosses JSON |

The repeatable Reborn bounty is the real dragon-token source again. The token
command is a shortcut for testing a second class or the second subclass gate
without a full playthrough. The eyes command is for testing the End and the first
dragon without grinding the whole eye hunt.

Do not use the commands to skip a bug you are trying to reproduce. Note in the
report that a command was used.

## 0.4.0 smoke test

Run this list first after the update; it covers everything that changed in 0.4.0
plus the systems it touches. A tick means the described result happened, not only
that the screen opened.

### Sighmonk mods

- [ ] Advancements Reloaded opens from the advancement key, not the vanilla screen,
      and the last earned advancement is focused.
- [ ] The Advancements chapter shows one card, `adv_cycle`, with no fixed chain.
- [ ] Earn one advancement and confirm `adv_cycle` reads `n/25` with the new
      total; relog and confirm the number is unchanged.
- [ ] Bank 25 advancements and claim `adv_cycle`: the card resets to `0/25`, the
      reward pays, and `/advancement` history is untouched.
- [ ] With two players online, each earns one advancement: `adv_cycle` shows each
      player their own `n/25`, and claiming on one leaves the other player's counter
      and card unchanged.
- [ ] Confirm the advancement counter is published by `sighmonk-advancements`
      (`sighmonk_advancements:advancement_cycle` in F3 or `/scoreboard`), and that
      no `sighmonk:advancements` stat remains.
- [ ] Eight grimoires have eight different recipes and appear in the Sighmonk
      creative tab; EMI shows no duplicate recipe for the same book.
- [ ] Spectral Hammer: the tooltip reads a 120 s cooldown and 210 mana at level 5;
      casting spends it, starts the cooldown and digs the full prism, not a capped one.
- [ ] Core logs the skill-tree fit line at login and the log has no new WARN.

### Playtest endgame

- [ ] Craft all four Dragon Crystals from Ignis, Maledictus, Scylla and Ender
      Guardian trophies.
- [ ] The ritual spawns a real Ender Dragon with the tier health bar, the portal
      stays closed during the fight, and the name shows `Tier 1`.
- [ ] The dragon attacks on EDF's timer instead of circling forever, damage lowers
      the tier bar, and relogging mid-fight keeps the bar and the portal closed.
- [ ] EDF's summoning wave brings Endermaptera, an End Islands Enderman, an Iron's
      Spells necromancer and a Born in Chaos bone imp instead of vanilla zombies.
- [ ] Kill it: `bosses_final_dragon` completes for everyone within 64 blocks, the
      repeatable card resets, and the next ritual spawns `Tier 2` with visibly more
      health.
- [ ] The exit portal returns as soon as the tagged dragon dies; abort a fight with
      `/kill @e[type=minecraft:ender_dragon,tag=sighmonk_playtest_dragon]` and confirm
      it also returns there, with no permanent lockout.
- [ ] `/sighmonk playtest reset-dragon` brings the next ritual back to tier 1.
- [ ] Placing a vanilla end crystal in the End is refused with a hint.
- [ ] `/sighmonk playtest tokens` and `/sighmonk playtest eyes` still work for ops.

### Client menus

- [ ] A fresh instance opens on the Foursworn title screen: pack-owned
      background, FOURSWORN wordmark and the current pack version. Singleplayer,
      Multiplayer, Mods and Options each open their screen.
- [ ] The "Report a bug" button on the title screen opens the GitHub issue
      chooser in the browser.
- [ ] In a world and on a server, Esc shows the bottom-left "Report a bug"
      button; it opens the same issue chooser and never covers the vanilla pause
      buttons. Closing the browser returns to a working pause menu.
- [ ] Shrink the window and raise the GUI scale: the title and version stay on
      screen without overlapping the vanilla buttons.

### Skills and classes

- Open the skills screen with `K`; check every tab renders and the tree is usable
  at the current GUI scale (see the known zoom issue below).
- Buy a class gate after the Adventurer capstone; confirm the token menu lists the
  class and that tokens only go into the tree they were spent on.
- Finish a class tree, pick one subclass, then use the dragon tokens to test the
  other discipline of the same class.
- Fill a subclass tree completely: the limit is 29 points for 29 nodes.
- Relog and confirm points, unlocked nodes and class/subclass tags persist.
- Spend tokens into a full tree and confirm the amount is capped, not lost.

### Quests and rewards

- Complete Awakening, Hearth and Trade, Beneath the Stone, The Burning Gate, The
  Long Night, Mastery and Collector; check each reward and the chapter gates.
- Confirm the Bosses chapter shows all 24 cards, including the four trophies and
  both dragon cards.
- Kill one trophy boss with two players nearby and confirm both complete their
  `bosses_ritual` task, even if only one landed the killing blow.
- Check the advancement cycle and that the counter survives a relog.
- Check that no quest references a missing item or a removed boss.

### Eye hunt and the End

- Kill at least one eye boss with one player and again with two players nearby.
  Exactly one eye should drop, and the kill should count for both players.
- Collect twelve different eyes and open the End portal.
- Kill the first Ender Dragon; check the EDF bar, the Mad phase and the miniboss.
- Place a vanilla end crystal in the End and confirm it is refused with a hint.
- Craft the four Dragon Crystals and run the ritual. Confirm a real Ender Dragon
  appears (tier bar and attacks), the portal stays closed during the fight and the tier
  in its name matches the last kill.
- Kill it and confirm `bosses_final_dragon` completes for every player nearby, the
  repeatable card resets, and the next ritual is one tier stronger.
- Confirm the custom apocalypse bosses and their sigils do not exist.

### Structures and world generation

- Run `/sighmonk locate` and confirm sixteen coordinates are printed.
- Visit the Wither Mausoleum and summon the Wither from its statue skull.
- Check the custom structures for cascading worldgen, floating pieces, cut-off
  rooms or missing loot, and record the seed and coordinates.
- Check Terralith/Tectonic/Incendium/Nullscape terrain around spawn and at the
  edges of explored chunks.

### Performance and stability

- Watch the first ten minutes of a new world; record stutter, memory warnings and
  worldgen faults from `config/chunksmith/worldgen-faults.txt`.
- Try a long flight with Distant Horizons, a Create factory and a busy village.
- If the client stutters, run `/spark profiler --timeout 120` **before** the lag,
  reproduce it, and attach the uploaded `https://spark.lucko.me/...` link. A profile
  that was never stopped or uploaded has no link to analyse.

### Multiplayer

- Test two players fighting one boss, opening the same quest, using voice chat and
  reconnecting after a server restart.
- Confirm the eye drop and quest credit are not duplicated or lost in co-op.
- Confirm the server does not kick players for a mismatched pack version.

## Known issues and not-bugs

Report these only if the behaviour differs from the description:

- The skills screen opens centred but too zoomed in on some GUI scales (#268).
- Rendering another player on a ladder can crash with
  `Cannot get config value before config is loaded` from `eyeconfig`; it is the
  documented Eye Config + Not Enough Animations pair in
  [performance.md](performance.md#ladder-render-crash-eye-config--not-enough-animations).
  Remove Not Enough Animations from that instance as a local workaround.
- Distant Horizons world-gen log spam is gone on 3.3.3 with the shipped `ERROR`
  file level: the 2026-12-15 session logged 0 `BiomeWrapper` lines and 0
  `FinalizeSpawnEvent: null` events. The `forge:*` unknown-attribute warnings
  remain upstream; they are harmless and documented in
  [performance.md](performance.md#known-third-party-noise).
- The sixteen eye bosses keep their own mod health bars; a unified treatment is
  tracked in #262.
- The custom apocalypse bosses and the custom Reborn dragon are not in this build.
  The ritual dragon is the ordinary EDF fight with scaled attributes; its health bar
  is script-owned because a command summon cannot join `EndDragonFight`, so EDF's
  scripted lightning and fangs do not scale with the tier; contact damage does.
- Size scaling on the dragon depends on the `generic.scale` attribute; if a client
  renders it at normal size, report it rather than treating it as a crash.
- Relics, Artifacts, villager trading and enchanting balance are first pass
  (#198-#201). Feedback is welcome, but it is not a crash.
- The respec item **Echo of Rebirth** is intentionally disabled by
  `config/sighmonk.json`; right-clicking a creative-given copy only prints a
  disabled message.
- Create: Ironworks recipe parse errors, GeckoLib animation warnings, the C2ME
  entity-status race and the other entries in
  [performance.md](performance.md#known-third-party-noise) are known third-party
  noise.
- The Wither Mausoleum NBT is generated; `/place structure` and an actual world
  are the real checks.

## Switching the playtest mode

The playtest endgame is a file swap, not a permanent cut. From a clone:

```powershell
# restore the custom apocalypse bosses, the custom Reborn dragon and their quests
.\scripts\playtest.ps1 -Disable

# put the trophy recipes and the buffed vanilla dragon back
.\scripts\playtest.ps1 -Enable
```

The script moves the WIP originals back to their real paths, stages the playtest
variants in `wip/playtest/`, refreshes `index.toml` and runs the validation. After
`-Disable`, run `/function endfight:config/setup_config` once in every existing
world so the ordinary dragon returns to 500 health.

## Reporting a bug

Open a GitHub issue with the **Playtest bug** template and include:

1. Pack version (`foursworn-vX.Y.Z`) and where it came from (client or server
   `.mrpack`).
2. Singleplayer, LAN or dedicated server; number of players.
3. Steps to reproduce, expected result and actual result.
4. Seed and coordinates for world generation, structures or terrain.
5. `logs/latest.log` and any `crash-reports/` file from the session. Do not paste
   only the last line of a stack trace.
6. A screenshot or a short clip for visual problems.
7. Whether a playtest command (`/sighmonk playtest ...`) was used.

Keep a copy of the save before testing a destructive change. The pack writes
normal world data; there is no automatic backup.
