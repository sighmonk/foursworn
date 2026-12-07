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
custom encounter that renders as an Ender Dragon, hovers, has 1500 HP, three
phases and new attacks. It spawns when four end crystals are placed at the exit
portal after the first kill; the KubeJS script removes any vanilla dragon Better
End Island manages to summon and runs `/boss spawn sighmonk_ender_dragon_reborn`.
On death, Fiw Bosses runs
`execute at {x} {y} {z} as @a[distance=..64] run heracles dummy
sighmonk_final_dragon`, so every nearby player gets quest credit, including a
Summoner whose summons did the damage.

The spawn is defensive:

- the KubeJS script clamps the spawn to `y >= 80` so the boss cannot appear below
  the island and fall into the void,
- the definition carries `arena.radius: 72`, so the fight is pulled back to the
  island instead of drifting off,
- `fluid.fireImmune` and `drownImmune` are on, and `floats` is off,
- `sighmonk_first_dragon_defeated` is set by a dragon death in the End **and** by
  the `minecraft:end/kill_dragon` advancement, so a world that killed the dragon
  before this script existed still gets the reborn fight.

## The reborn ritual

Four end crystals are not enough. The second dragon is a ritual:

| Trophy | Boss | Drop |
| --- | --- | --- |
| Nether Star | The Wither | guaranteed |
| `cataclysm:monstrous_horn` | Netherite Monstrosity | guaranteed |
| `bosses_of_mass_destruction:ancient_anima` | Night Lich | guaranteed, count 2 |
| `mowziesmobs:wrought_helmet` | Ferrous Wroughtnaut | guaranteed on a player kill |

The player who triggers the respawn must carry one of each. KubeJS checks the
nearest player within 80 blocks, tells them what is missing when something is
absent, and otherwise consumes one of each and spawns the boss. On success the
four crystals are consumed with the trophies; on a failed check they stay in place,
so the player can fetch the missing trophy and place another crystal to try again.

Better End Island only recognises four crystals at its own spots (7 blocks out
from the exit portal at `portalY + 1`) or at the vanilla fallback (2 blocks out at
`portalY - 2`). A normal-looking ring on the portal frame does not match either and
the mod fails silently, so the script also watches crystal placement: every
crystal placed in the End after the first dragon reports `x/4` in chat, and the
fourth one runs the ritual itself. `/boss list` shows the live boss; the script
skips the check while a `fiw_bosses:boss` is already in the End.

The quest `bosses_ritual` tracks the four kills, and `bosses_final_dragon`
depends on `bosses_first_dragon` and `bosses_ritual`, so the book mirrors the
gameplay gate.

## The End island

The central island is rebuilt by **YUNG's Better End Island**
(`yungs-better-end-island`, 1.21.1 NeoForge `3.1.2`). It replaces the flat disc
and the plain pillars with a designed arena and changes how the fight starts. The
pack already ships YUNG's API and seven other YUNG structures, so nothing else was
needed.

EDF Remastered still owns the first dragon: the Better End Island layout changes
the terrain, not the dragon entity, so the scoreboards and the Mad phase keep
working. The KubeJS replacement runs on top of both, and the Ender Dragon Reborn
keeps the island as its arena.

## Tuning

| Mod | File | What it controls |
| --- | --- | --- |
| Cataclysm | `config/cataclysm-common.toml` | per-boss `combat_config.health_multiplier`, `attack_multiplier`, `damage_cap` |
| Mowzie's | Mowzie's server config | per-boss `combat_config.health_multiplier`, `attack_multiplier` |
| BOMD | BOMD common config | per-boss `health`, `armor`, `attack` |
| Iron's Spells | `config/irons_spellbooks-server.toml` | `["Boss Config".*]` `additionalHealth`, `additionalAttackDamage`, `additionalSpellPower` |
| Ender Dragon | `config/endfight` scoreboards | `DragonHealth`, `DivisionConstant`, Mad threshold |
| Final dragon | `config/fiw_bosses/bosses/sighmonk_ender_dragon_reborn.json` | health, armor, damage, phases, abilities, minions, loot |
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
6. Place four end crystals in the End: the vanilla dragon is replaced by Ender
   Dragon Reborn with its own boss bar. `logs/latest.log` shows
   `[sighmonk] replacing dragon with sighmonk_ender_dragon_reborn at ...`.
7. Kill the final boss: `bosses_final_dragon` completes in the Bosses chapter.
8. Run `/boss validate`; it reports any Fiw Bosses JSON problem.
9. Run `/place structure sighmonk:wither_mausoleum` and check the capsule, the
   two skulls and the empty third neck; details in [boss-arenas.md](boss-arenas.md).
10. Run `/sighmonk locate` and confirm all sixteen structures are found.
