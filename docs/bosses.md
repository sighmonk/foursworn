# Boss progression and the Eye Hunt

The pack turns End Remastered into a boss gate: sixteen Overworld and Nether
bosses each carry one unique eye, and the End portal accepts twelve different
eyes. The first Ender Dragon is the two-thirds point; every respawn after it is a
custom final boss.

## Boss sources

Boss Checklist is the in-game index, but it sorts by mod, not by progression.
This page is the authoritative order.

| Mod | Bosses |
| --- | --- |
| L_Ender's Cataclysm | The Harbinger, Netherite Monstrosity, Ignis, The Leviathan, Ancient Remnant, Maledictus, Scylla, Ender Guardian. Mini-bosses: Amethyst Crab, Kobolediator, Wadjet, The Prowler, The Watcher, Coralssus, Clawdian, Aptrgangr, Ender Golem. |
| Mowzie's Mobs | Ferrous Wroughtnaut, Umvuthi, Frostmaw, Tongbi the Sculptor. Mini-bosses: Naga, Bluff, Foliaath. |
| Bosses of Mass Destruction | Night Lich, Void Blossom, Nether Gauntlet, Obsidilith. |
| Iron's Spells 'n Spellbooks | The Dead King, Echo of Tyros (First Flamebearer). |
| Alex's Caves | Luxtructosaurus. Tremorzilla is a mini-boss. |
| Mutant Monsters | Mutant Zombie, Mutant Skeleton, Mutant Creeper, Mutant Enderman. |
| Born in Chaos | Lord Pumpkinhead, Supreme Bonescaller, Nightmare Stalker, Krampus, Fallen Chaos Knight, Mother Spider, Lifestealer and the other mini-bosses. |
| Illager Invasion | Invoker, Necromancer, Sorcerer and the other illager bosses. |
| Incendium | Hovering Inferno. |
| Vanilla | Wither, Elder Guardian, Warden, Evoker. |
| Dark Doppelganger | Dark Doppelganger. |
| Gateways to Eternity | Wave encounters, not a single named boss. |

There are more than enough bosses. The sixteen below are the main eye route;
everything else is optional.

## The sixteen eye bosses

The order is the recommended route. All sixteen quests unlock together, so a
kill made out of order still counts.

| # | Boss | Mod | Where | Eye | Role |
| --- | --- | --- | --- | --- | --- |
| 1 | Ferrous Wroughtnaut | Mowzie's | Overworld, Wrought Chamber | Lost Eye | core |
| 2 | Night Lich | BOMD | Overworld, Lich Tower in cold biomes | Undead Eye | core |
| 3 | The Dead King | Iron's Spells | Overworld, Catacombs | Magical Eye | core |
| 4 | Umvuthi, the Sunbird | Mowzie's | Overworld, Umvuthana Grove | Evil Eye | core |
| 5 | Frostmaw | Mowzie's | Overworld, snowy biomes | Cold Eye | core |
| 6 | Tongbi, the Sculptor | Mowzie's | Overworld, Monastery | Cryptic Eye | core |
| 7 | Invoker | Illager Invasion | Overworld, Illager Fort | Witch Eye | optional |
| 8 | Netherite Monstrosity | Cataclysm | Nether, Burning Arena | Cursed Eye | core |
| 9 | Ignis | Cataclysm | Nether, Soul Black Smith | Nether Eye | core |
| 10 | The Wither | Vanilla | summoned; custom Wither Mausoleum in the Overworld | Wither Eye | core |
| 11 | The Harbinger | Cataclysm | Overworld, Ancient Factory; wake it with a Nether Star | Rogue Eye | core |
| 12 | Ancient Remnant | Cataclysm | Overworld, Cursed Pyramid in the desert | Old Eye | core |
| 13 | Luxtructosaurus | Alex's Caves | Overworld, Primordial Caves | Exotic Eye | optional |
| 14 | Maledictus | Cataclysm | Overworld, Frosted Prison in snowy plains | Corrupted Eye | core |
| 15 | Scylla | Cataclysm | Overworld, Acropolis above a warm ocean | Guardian Eye | optional |
| 16 | The Leviathan | Cataclysm | Overworld, Sunken City in a deep ocean | Black Eye | optional |

The core twelve are 1-6, 8-12 and 14. The four optional bosses are 7, 13, 15 and
16. A player who skips all four still has twelve eyes. The optional bosses are
also the spare source if an eye is lost.

Fifteen of the sixteen bosses already have a mod structure. The Wither is the
exception: the pack adds the **Wither Mausoleum**, an underground obsidian
capsule with a two-skull statue, a missing third skull and a soul sand altar.
The full structure table, range tuning and locator are in
[boss-arenas.md](boss-arenas.md).

Why this order:

- The Wither (#10) must come before the Harbinger (#11): the Ancient Factory boss
  is dormant until it is woken with a Nether Star.
- Act III is the Nether block: fire resistance, blaze rods and the first
  netherite.
- Cataclysm's ocean and desert bosses are the late Overworld block; the ocean
  structures are the slowest to find, which is why Scylla and the Leviathan are
  optional.
- L_Ender's Cataclysm's Ender Guardian and BOMD's Obsidilith are End bosses, so
  they are after the first dragon.

## The eye gate

End Remastered adds sixteen eyes and the End portal requires twelve different
ones. The pack only ships one source for each eye: its boss.

- `config/eyeconfig.json` runs `remove_defaults` for all sixteen eyes. This
  strips chest loot, structure loot and mob drops.
- `kubejs/server_scripts/sighmonk_bosses.js` removes the crafted eyes
  (`endrem:exotic_eye`, `endrem:undead_eye`, `endrem:witch_eye`).
- `config/EndRemastered-NeoForge/endrem.json` disables the Cryptic Eye enchanting
  roll and the Evil Eye cleric trade.
- The same KubeJS file drops the eye on the boss death. The drop is a separate
  item entity, not part of `LivingDropsEvent`.

The last point matters in co-op: Multiplayer Bosses cancels
`LivingDropsEvent` for bosses when more than one player is nearby and replaces it
with per-player loot rolls. An eye added to that event would be lost. The
KubeJS drop happens outside that event, so every boss still gives exactly one
eye while Multiplayer Bosses keeps its per-player loot.

The portal needs distinct eyes, so duplicate eyes do not help. Eyes do not break
on throw (`EYE_BREAK_PROBABILITY: 100`), so every dropped eye stays available. Most
eye bosses can be fought again: Eternal Hunts has summoning effigies for the
Cataclysm, Mowzie's and Born in Chaos bosses, BOMD has Brimstone Nectar, and
Cataclysm bosses have their own respawners. The four optional bosses are the main
safety margin if an eye is somehow lost.

## After the first dragon

The first Ender Dragon is the EDF Remastered fight: 500 HP, the Mad phase and the
EDF miniboss. With sixteen bosses before it, it lands around two-thirds of the
full boss list.

The last third is the End and the optional endgame:

| Boss | Mod | Where |
| --- | --- | --- |
| Ender Guardian | Cataclysm | End, Ruined Citadel |
| Obsidilith | BOMD | End, Obsidilith Arena |
| Void Blossom | BOMD | Overworld, underground cavern |
| Nether Gauntlet | BOMD | Nether, Gauntlet Arena |
| Echo of Tyros | Iron's Spells | Nether, Citadel |
| Hovering Inferno | Incendium | Nether |
| Cataclysm mini-bosses | Cataclysm | Ancient Factory, Cursed Pyramid, Lush Caves and other structures |
| Mutant and Born in Chaos bosses | Mutant Monsters, Born in Chaos | various |
| Gateways to Eternity | Gateways to Eternity | wave encounters |

The final boss is **Ender Dragon Reborn**, defined in
`config/fiw_bosses/bosses/sighmonk_ender_dragon_reborn.json`. It is a Fiw Bosses
custom encounter that renders as an Ender Dragon, hovers, has 1500 HP in its base
tier, three phases and new attacks. It spawns from the four-crystal ritual below.
Four vanilla end crystals on Better End Island's four bedrock anchors still start
the normal Ender Dragon respawn; that is a separate, repeatable fight and never
produces the reborn boss. On death, Fiw Bosses runs
`execute at {x} {y} {z} as @a[distance=..64] run heracles dummy
sighmonk_final_dragon`, so every nearby player gets quest credit, including a
Summoner whose summons did the damage. That dummy completes the one-time
`bosses_final_dragon` card and the repeatable `bosses_final_dragon_repeat` card, so
the kill pays quest tokens only; the boss definition grants no points.

## Dragon points and tiers

Dragons no longer hand out skill points. The first Ender Dragon used to pay 1 Draconic
Legacy point within 128 blocks, and every Reborn kill used to pay 1 Draconic Legacy and
1 Adventurer point per participant through `rewards.participantCommands`, plus
`sighmonk:tree_points` into every unlocked class and subclass tree. All of that is
gone. A kill is worth exactly the quest tokens it completes, and
`bosses_final_dragon_repeat` is the repeatable source: four skill tokens and one
`sighmonk_tokens:dragon_token`, which can only be spent in Draconic Legacy.

The `sighmonk-end` mod stores the next spawn tier in its saved ritual data and
reads the live boss variant when the boss dies: `tier = min(currentTier + 1, 12)`.
Tier 1 is the base definition; `tier_2` to `tier_12` are Fiw Bosses difficulty
variants with
`healthMultiplier = 1 + 0.35*(tier-1)` and
`damageMultiplier = 1 + 0.15*(tier-1)`. The mod runs
`/boss spawn sighmonk_ender_dragon_reborn variant tier_<n> 0 <y> 0` and logs the
tier. After tier 12 the last variant repeats; the fight, phases, abilities and loot
never change, only the numbers. Loot is not scaled, so the rewards stay predictable.

The spawn is defensive:

- the mod clamps the spawn to `y = max(portalY + 25, 100)` so the boss cannot
  appear below the island and fall into the void,
- the definition carries `arena.radius: 72`, so the fight is pulled back to the
  island instead of drifting off,
- `fluid.fireImmune` and `drownImmune` are on, and `floats` is off,
- `sighmonk_first_dragon_defeated` is set by a dragon death in the End **and** by
  the `minecraft:end/kill_dragon` advancement, so a world that killed the dragon
  before this update still gets the reborn fight.

## The reborn ritual

The custom final boss needs four **Dragon Crystals**, one of each colour. Vanilla
end crystals stay available, recipe included: after the first dragon, four of them
on Better End Island's four bedrock anchors (or the vanilla portal spots) start the
normal Ender Dragon respawn. The two summons use different items, so the normal
fight and the reborn fight cannot be confused.

The chain is four steps deep:

| Step | Recipe | Notes |
| --- | --- | --- |
| Any End eye -> sigil | one eye from `#sighmonk:end_eyes` + the colour block | redstone=red, emerald=green, lapis=blue, amethyst=purple |
| Sigil -> boss | right-click with the sigil | Fiw Bosses `summon`, one alive at a time |
| Boss -> core | guaranteed loot drop | `kubejs:apocalypse_core_<color>` |
| Core -> crystal | 7 glass + core + eye of ender | `sighmonk_end:dragon_crystal_<color>` |

The four apocalypse bosses are placeholders on top of existing mod bosses that the
sixteen-eye route does not use:

| Colour | Boss | Entity | Mod |
| --- | --- | --- | --- |
| red | Echo of Tyros, the Crimson Flame | `irons_spellbooks:fire_boss` | Iron's Spells |
| green | Lord Pumpkinhead, the Verdant Rot | `born_in_chaos_v1:lord_pumpkinhead` | Born in Chaos |
| blue | Void Blossom, the Azure Bloom | `bosses_of_mass_destruction:void_blossom` | BOMD |
| purple | Ender Guardian, the Violet Warden | `cataclysm:ender_guardian` | L_Ender's Cataclysm |

Their definitions live in `config/fiw_bosses/bosses/sighmonk_apocalypse_<color>.json`.
They render through Fiw Bosses disguises (`baseEntity: "custom"` plus
`renderEntity`), have three phases, an arena leash and a guaranteed core.
Replacing them with bespoke encounters is tracked separately.

### Where the crystals hold

A Dragon Crystal can be placed on bedrock or obsidian anywhere in the End, but
only the four Better End Island ritual anchors count for the summon. The anchors
are the four blocks one level above the exit portal, at radius 7 along the four
horizontal directions (`portalCenter.above().relative(horizontalDirection, 7)`).

Placement is checked as it happens:

- a crystal on dirt, stone or any other support breaks with a chat hint;
- a crystal on bedrock/obsidian but not on an anchor stays in place and gets a
  hint that it is not on a ritual anchor and will not count;
- four different colours placed off-anchor all stay in place and produce a single
  "probably in the wrong place" message instead of being consumed.

Outside the End the block is only decorative and is not restricted.

### Placement and spawn

`sighmonk-end` watches placement and breaking of the four crystal blocks. Every
placement on an anchor reports `x/4` and the colours still missing; a broken or
displaced crystal stops counting. Nothing is stored per colour in KubeJS any more.

When the fourth distinct colour stands on the fourth anchor, the first dragon has
been defeated and no reborn boss is alive, the mod starts the vanilla-like ritual:

1. the exit portal is closed by replacing its `minecraft:end_portal` blocks with
   air (the positions are saved for the reopen);
2. four ritual beam crystals appear one block above the custom crystals and their
   beams point at the portal centre, then at each tower top in turn;
3. the tower crystals are restored one by one at the vanilla 40-tick cadence;
4. after the last tower the beams point at the boss spawn point, the mod runs
   `execute in minecraft:the_end run boss spawn sighmonk_ender_dragon_reborn
   variant tier_<n> 0 <max(portalY + 25, 100)> 0`, grants `minecraft:end/respawn_dragon`
   to every player within 64 blocks and removes the four custom crystals.

The spawn is above the Better End Island roof, because a dragon-sized hitbox does
not fit inside the tower; the boss then hovers down. The portal stays closed until
the boss dies, then it is restored. If the ritual is interrupted, the spawn is
refused or the server restarts without a live boss, the portal reopens and the
placed crystals stay where they are. There are no refunds: a player who wants the
crystals back mines them normally.

The crystal block and the item are both explosion- and fire-resistant, so a nearby
creeper, an end crystal blast or lava cannot destroy the ritual materials.

The mod loads without Fiw Bosses: the boss is spawned through the existing
`/boss spawn` command and its id and variant are read through a defensive
reflection bridge.

Older builds can still have Dragon Crystals standing in the End. They are ordinary
blocks now; place them on the four anchors to use them.

The ritual no longer depends on items the player carries, and a normal vanilla
dragon is a separate summon, so a reborn fight can never be confused with one.

The quest `bosses_ritual` tracks the four boss kills through the
`sighmonk_apocalypse_<color>` dummies, and `bosses_final_dragon` depends on
`bosses_first_dragon` and `bosses_ritual`, so the book mirrors the gameplay gate.

## The End island

The central island is rebuilt by **YUNG's Better End Island**
(`yungs-better-end-island`, 1.21.1 NeoForge `3.1.2`). It replaces the flat disc
and the plain pillars with a designed arena and changes how the fight starts. The
pack already ships YUNG's API and seven other YUNG structures, so nothing else was
needed.

EDF Remastered still owns the first dragon: the Better End Island layout changes
the terrain, not the dragon entity, so the scoreboards and the Mad phase keep
working. The `sighmonk-end` ritual runs on top of both, and the Ender Dragon Reborn
keeps the island as its arena.

## Tuning

| Mod | File | What it controls |
| --- | --- | --- |
| Cataclysm | `config/cataclysm-common.toml` | per-boss `combat_config.health_multiplier`, `attack_multiplier`, `damage_cap` |
| Mowzie's | Mowzie's server config | per-boss `combat_config.health_multiplier`, `attack_multiplier` |
| BOMD | BOMD common config | per-boss `health`, `armor`, `attack` |
| Iron's Spells | `config/irons_spellbooks-server.toml` | `["Boss Config".*]` `additionalHealth`, `additionalAttackDamage`, `additionalSpellPower` |
| Ender Dragon | `config/endfight` scoreboards | `DragonHealth`, `DivisionConstant`, Mad threshold |
| Final dragon | `config/fiw_bosses/bosses/sighmonk_ender_dragon_reborn.json` | health, armor, damage, phases, abilities, minions, loot, `tier_2`-`tier_12` multipliers |
| Apocalypse bosses | `config/fiw_bosses/bosses/sighmonk_apocalypse_*.json` | the four sigil bosses and their guaranteed cores |
| Co-op | ScalingMobs, Multiplayer Bosses | nearby-player health scaling and per-player boss loot |

No extra difficulty mod is required for the shipped bosses. Alex's Caves'
Luxtructosaurus and the Mutant Monsters do not expose a per-boss config; they are
optional. If they ever need tuning, use a KubeJS spawn hook or a dedicated
attribute mod rather than adding a second boss framework.

## Multiplayer notes

- Multiplayer Bosses scales boss health from nearby players and, for bosses, rolls
  the boss loot table once per player (loot bags or plain drops).
- Its `Should Scale Boss Drops` option is not read by the 1.0.0 drop handler; the
  `Flat Drop Multiplier` setting is the only way to turn the extra rolls off.
  This pack leaves the default on because the eye is dropped by KubeJS.
- The sixteen eye bosses give one eye per kill, not one per player. One set of
  twelve eyes opens the portal for the world. If every player needs their own
  set, that is a different design and would duplicate eyes.
- The custom final dragon is not in the Multiplayer Bosses boss list, so it does
  not get extra health from player count. Its 1500 HP is tuned for a group; raise
  `health` in its JSON if the server regularly runs more players.

## In-game checks

1. Open a dungeon, mineshaft or igloo chest: no End Remastered eye.
2. Kill one eye boss: exactly one eye item appears; check it in co-op with two
   players.
3. Use `/eyeconfig simulate` and the `eyeconfig` debug log if a chest still has an
   eye.
4. Open the End portal with twelve different eyes.
5. Kill the first dragon: EDF health bar, Mad phase and miniboss.
6. Craft one sigil from an eye and use it: the matching apocalypse boss spawns,
   and its core drops on death.
7. Craft the four Dragon Crystals and place one colour on each of the four
   radius-7 anchors inside the Better End Island tower: the portal closes, the
   tower crystals return one by one, Ender Dragon Reborn spawns with its own boss
   bar, `The End... Again...` is granted to nearby players and the four custom
   crystals disappear. `logs/latest.log` shows the ritual and tier messages.
8. Try placing a crystal on dirt in the End: it breaks with a hint. Place one on
   bedrock/obsidian away from an anchor: it stays and warns that it will not count.
   Place four different colours off-anchor: all four stay and the "probably in the
   wrong place" message appears.
9. Place four vanilla end crystals on the four bedrock anchors inside the Better
   End Island tower: a normal Ender Dragon respawns and no reborn boss appears.
10. Kill the final boss: the portal reopens, `bosses_final_dragon` and
    `bosses_final_dragon_repeat` complete in the Bosses chapter and every nearby
    player can claim their tokens. No skill points are granted. Respawn it and
    confirm the next spawn uses `tier 2`.
11. Run `/boss validate`; it reports any Fiw Bosses JSON problem.
12. Run `/place structure sighmonk:wither_mausoleum` and check the capsule, the
   two skulls and the empty third neck; details in [boss-arenas.md](boss-arenas.md).
13. Run `/sighmonk locate` and confirm all sixteen structures are found.



