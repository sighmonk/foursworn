# Boss progression and the Eye Hunt

The pack turns End Remastered into a boss gate: sixteen Overworld and Nether
bosses each carry one unique eye, and the End portal accepts twelve different
eyes. The first Ender Dragon is the two-thirds point; every respawn after it is a
custom final boss.

> **Work in progress.** The four apocalypse encounters and the **Ender Dragon
> Reborn** fight are playable but unfinished. Today the bosses render as borrowed
> mod entities, the remaining health bars are being reworked (#262), and the
> dragon's phases are still being tuned. Boss ids, the Dragon Crystal ritual and the
> `tier_2`-`tier_12` scaling are stable and will not move. The current state and
> the model work are tracked in
> [#332](https://github.com/sighmonk/foursworn/issues/332),
> [#333](https://github.com/sighmonk/foursworn/issues/333) and
> [#334](https://github.com/sighmonk/foursworn/issues/334); the licence search is
> written up in [boss-models.md](boss-models.md).

**Playtest build.** The four custom `sighmonk_apocalypse_*` bosses, their sigils
and cores, and the custom `sighmonk_ender_dragon_reborn` definition are staged in
`wip/` and are not shipped. The ritual still works: the four Dragon Crystals are
crafted from Cataclysm endgame trophies (Ignis, Maledictus, Scylla, Ender Guardian)
and the ritual raises a real EDF Ender Dragon whose health, damage, size and speed
grow with every kill. The three Heracles quests are back as dummy-based variants
with shared co-op credit. Vanilla end-crystal respawn is blocked. The tier table,
recipes and the switch back are in [playtest.md](playtest.md).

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
capsule with a one-skull statue, two snapped-off necks and a soul sand altar.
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

## Summon items

Every Eye Hunt boss except the Wither has a craftable summon item, so a boss can
be called without finding its structure. The Wither is deliberately left out: it
is still built on the skull altar in the Wither Mausoleum. The items live in
`kubejs/startup_scripts/sighmonk_summon_items.js`, the right-click handler in
`kubejs/server_scripts/sighmonk_summon.js` and the recipes in
`kubejs/server_scripts/sighmonk_summon_recipes.js`.

| Boss | Item | Recipe (plus an Eye of Ender in the centre) |
| --- | --- | --- |
| Ferrous Wroughtnaut | `sighmonk:summon_wroughtnaut` | 4 netherite ingot, 4 iron block |
| Night Lich | `sighmonk:summon_night_lich` | 4 bone block, 2 wither skeleton skull, 2 soul lantern |
| The Dead King | `sighmonk:summon_dead_king` | 4 gold block, 4 amethyst shard |
| Umvuthi, the Sunbird | `sighmonk:summon_umvuthi` | 4 gold block, 4 blaze rod |
| Frostmaw | `sighmonk:summon_frostmaw` | 4 netherite ingot, 4 blue ice |
| Tongbi, the Sculptor | `sighmonk:summon_sculptor` | 4 diamond block, 4 amethyst shard |
| Invoker | `sighmonk:summon_invoker` | 4 emerald block, 4 lapis block |
| Netherite Monstrosity | `sighmonk:summon_netherite_monstrosity` | 4 netherite ingot, 4 ancient debris |
| Ignis | `sighmonk:summon_ignis` | 4 magma cream, 4 blaze rod |
| The Harbinger | `sighmonk:summon_harbinger` | 4 netherite ingot, 2 crying obsidian, 2 nether star |
| Ancient Remnant | `sighmonk:summon_ancient_remnant` | 4 gold block, 4 diamond block |
| Luxtructosaurus | `sighmonk:summon_luxtructosaurus` | 4 fire charge, 4 Ignitium Ingot |
| Maledictus | `sighmonk:summon_maledictus` | 4 netherite ingot, 4 packed ice |
| Scylla | `sighmonk:summon_scylla` | 4 netherite ingot, 4 prismarine bricks |
| The Leviathan | `sighmonk:summon_leviathan` | 4 netherite ingot, 4 prismarine shard |

Right-click consumes one item and spawns the boss at the player. The handler
refuses to spawn a second copy of the same boss within 128 blocks, so the item is
not consumed while one is alive. The eye still drops only from the kill, one per
boss, so the summon never bypasses the eye gate. The Harbinger still needs its
Nether Star wake after it spawns.

The four Dragon Crystal bosses have separate summon items,
`sighmonk:summon_apocalypse_red`, `_green`, `_blue` and `_purple`. They are staged
in `wip/` with the bosses and their sigils: each recipe takes 4 netherite ingots,
4 of the colour's Cataclysm trophy (Ignitium Ingot, Cursium Ingot, Essence of the
Storm, Gauntlet of Guard) and an Eye of Ender, and Fiw Bosses handles the
right-click summon through each boss's `summon` list.

## After the first dragon

The first Ender Dragon is the EDF Remastered fight: 500 HP, the Mad phase and the
EDF miniboss. With sixteen bosses before it, it lands around two-thirds of the
full boss list.

The eight signature grimoires are crafted, not handed out by the skill tree. Each
recipe takes 4 Dragonskin, 2 Arcane Essence, 2 school runes and a Ruined Book.
Dragonskin only drops from the Ender Dragon (6-10 per kill), so the craft opens
with the first dragon and one kill is enough for one or two books.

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
`wip/config/fiw_bosses/bosses/sighmonk_ender_dragon_reborn.json` (the playtest build
uses the trophy ritual and a real dragon instead, see [playtest.md](playtest.md)). It
is a Fiw Bosses custom encounter that renders as an Ender Dragon, hovers, has 1500
HP in its base tier and new attacks. It spawns from the four-crystal ritual below.
The fight is work in progress: the model is still a placeholder,
while its id, tier scaling, loot and phase thresholds stay stable.
The dragon draws its own phase-aware bar since `sighmonk_bosses` 1.5.0: the client
shows the display name, the health numbers and four segments at 100 / 75 / 50 / 25
percent with the active phase's name, and the plain Fiw bar is hidden for this boss
only. The bar is client-side, so it needs the 1.5.0 pin.
The fight itself runs in `sighmonk_bosses`, which owns four phases at 100 / 75 / 50
/ 25 percent health (`data/sighmonk_bosses/dragon_phases.json`). The Fiw definition
mirrors those thresholds only for the speed and damage multipliers and the add
waves; it carries no ability list and no phase messages, so the dragon never runs a
second phase table.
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

The `sighmonk-bosses` mod stores the next spawn tier in its saved ritual data and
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
| Core -> crystal | 7 glass + core + eye of ender | `sighmonk_bosses:dragon_crystal_<color>` |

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
Replacing the borrowed models with bespoke encounters is tracked in
[#333](https://github.com/sighmonk/foursworn/issues/333) (model research) and
[#334](https://github.com/sighmonk/foursworn/issues/334) (implementation); both
are part of the WIP work in
[#332](https://github.com/sighmonk/foursworn/issues/332).

### Where the crystals hold

A Dragon Crystal can be placed on bedrock or obsidian anywhere in the End, but
only the four Better End Island ritual pedestals count for the summon. Each
pedestal is a six-block **bedrock** column standing eight blocks out from the exit
portal along the four horizontal directions, with its surface three blocks above
the portal block and the crystal slot one above that. The checks below use that
geometry, so a crystal on the pedestal, on the block the pedestal supports, or one
block either side still counts.

Placement is checked as it happens:

- a crystal on dirt, stone or any other support breaks with a chat hint;
- a crystal on bedrock/obsidian but not on a pedestal stays in place and gets a
  hint that names the ritual pedestals and their radius, and will not count;
- four different colours placed off-pedestal all stay in place and produce a single
  "probably in the wrong place" message instead of being consumed.

The hint text lives in `sighmonk-bosses`
(`message.sighmonk_bosses.crystal_not_pedestal`); it must name bedrock as well as
obsidian, because the pedestals are bedrock and vanilla's respawn pillars are
bedrock-topped too.

Outside the End the block is only decorative and is not restricted.

### How the anchors are derived

The offsets above were read out of YUNG's Better End Island 3.1.2, not measured in
game, and they cannot drift while the pin is exact:

- `tower_initial.nbt` holds the four pedestals as `gray_concrete` columns at
  `(+-8, 0..5, 0)` and `(0, 0..5, +-8)`; the tower's processor list replaces
  `gray_concrete` with bedrock, so each pedestal is six blocks of bedrock.
- The tower is placed at `portalLocation.below(5)` and the `end_portal` blocks come
  from `tower_bottom_open.nbt` at template y=2, which puts the pedestal surface at
  portal+3 and the crystal slot at portal+4.
- The same columns carry one `obsidian` at portal+12, the arch above the pedestal.
  It must never be read as the pedestal surface: the tower processor turns it into
  crying obsidian as the dragon kill count rises.
- `EndCrystalUtils` in the same jar looks for crystals at radius 7 because a
  radius-8 crystal's hitbox still covers that block. Radius 7 is the scan radius,
  not where the pedestal is built.

The offsets are not part of this repository: they are constants in `sighmonk-bosses`
(`dev.sighmonk.bosses.end.RitualAnchors`), so correcting one is a mod release, not a
pack change.

### Placement and spawn

`sighmonk-bosses` watches placement and breaking of the four crystal blocks. Every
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

## The apocalypse encounters

The four sigil bosses are one tuning pass in
`config/fiw_bosses/bosses/sighmonk_apocalypse_<color>.json`, not four copies of the
same fight. Each has a single identity, and its ability list, movement mode, arena
size and protection multipliers all point at it.

| Colour | Boss | Role | Movement | Fight shape |
| --- | --- | --- | --- | --- |
| red | Echo of Tyros, the Crimson Flame | sniper | `sniper` | Keeps its distance, one charged shot at a time, ground denial. Melee has to close; nobody gets to stand still. |
| green | Lord Pumpkinhead, the Verdant Rot | summoner | `guard_point` | Holds a point and floods it with adds. The boss itself barely hits; the adds and the pull do the work. |
| blue | Void Blossom, the Azure Bloom | caster | `side` | Strafes, throws hexes and fields, teleports out of melee, ends with a charged line cannon. |
| purple | Ender Guardian, the Violet Warden | bruiser | `berserk` | Slow, heavily armoured, every hit telegraphed. Ignores knockback, closes the gap with the slam, punishes greed. |

### Base stats

| | red | green | blue | purple |
| --- | --- | --- | --- | --- |
| `health` | 1180 | 780 | 940 | 760 |
| `armor` | 6 | 12 | 10 | 12 |
| `attackDamage` | 12 | 14 | 12 | 22 |
| `speed` | 0.33 | 0.28 | 0.3 | 0.27 |
| `knockbackResistance` | 0.8 | 0.9 | 0.85 | 1.0 |
| `arena.radius` | 40 | 32 | 44 | 36 |
| `bossBar` | RED / `NOTCHED_10` | GREEN / `NOTCHED_10` | BLUE / `NOTCHED_10` | PURPLE / `NOTCHED_10` |

Every pack boss uses the same bar shape: a themed colour with `NOTCHED_10`, so the
four apocalypse bosses and the reborn dragon read as one family. The sixteen eye
bosses belong to their own mods and draw their own bars (Cataclysm and Mowzie's use
a custom renderer, the others a vanilla `BossEvent`); the only knobs they expose are
Cataclysm's `custombossbar` and Illager Invasion's `invoker_boss_bar`, both left on.
The dragon is the exception: since `sighmonk_bosses` 1.5.0 it draws its own bar with
the four phase segments and the Fiw bar is hidden for that boss only.

Health and armour trade off against each other on purpose: the sniper has the most
health and the least armour, the bruiser the least health and the most armour. Vanilla
armour on a mob removes `armor / 25` of incoming damage (armour 12 removes 48%), so
`health / (1 - armor/25)` is the number to compare, not the raw health field.

### Phases

Every boss has three phases at 100%, 60% and 30% health. Phase 2 and 3 change what
the player has to do, not only how hard the boss hits: a new attack type, a new
minion, or a protection swing that closes the damage type the player was leaning on.
Phase 1 runs on the base protection map; phases 2 and 3 override single keys and
fall back to the base map for the rest.

| | red | green | blue | purple |
| --- | --- | --- | --- | --- |
| Base `melee` / `projectile` / `magic` | 0.95 / 0.85 / 1.0 | 1.0 / 0.95 / 0.9 | 0.9 / 1.0 / 0.95 | 0.85 / 0.95 / 0.9 |
| Base `fire` / `explosion` / `minecraft:mace` | 1.0 / 0.9 / 0.5 | 0.9 / 1.0 / 0.5 | 0.95 / 0.95 / 0.5 | 0.9 / 0.9 / 0.4 |
| Phase 2 (60%) `melee` / `projectile` / `magic` / `fire` | 0.85 / 1.0 / 0.95 / 0.95 | 0.85 / 0.95 / 1.0 / 1.0 | 1.0 / 0.9 / 1.0 / 1.0 | 1.0 / 0.9 / 1.0 / 1.0 |
| Phase 3 (30%) `melee` / `projectile` / `magic` / `fire` | 0.9 / 0.9 / 1.0 / 1.0 | 1.0 / 0.9 / 0.85 / 0.85 | 0.85 / 1.0 / 0.9 / 0.9 | 0.9 / 1.0 / 0.85 / 0.85 |
| Phase 2 speed / damage multiplier | 1.1 / 1.1 | 1.0 / 1.05 | 1.1 / 1.1 | 1.05 / 1.1 |
| Phase 3 speed / damage multiplier | 1.15 / 1.2 | 1.05 / 1.15 | 1.2 / 1.25 | 1.15 / 1.2 |

`protection` is a multiplier on the damage the boss takes, so `0.85` means "takes 15%
less". `fire` is set to the same value as `magic` on every boss and phase: the mod
classifies fire damage before projectiles and magic, so leaving `fire` unset would
let fire spells skip the boss's protection entirely. The world item key
(`minecraft:mace`) is checked before the damage type and caps the mace's burst on
all four.

### Attack orders

`phases[].abilities` is not a set: the mod registers the list in order, and the first
four entries become goal priorities 1-4 (the rest share priority 5). A higher-priority
ability preempts a lower one whenever both are off cooldown, so the longest cooldown
is listed first and the short filler last. Reordering a list changes the fight even if
every number stays the same.

### Red: Echo of Tyros

| Phase | Ability | `cooldownTicks` | Telegraph | Numbers |
| --- | --- | --- | --- | --- |
| 1 | `arrow_rain` | 240 | `warnTicks` 36 | 8 arrows, damage 5, radius 7, height 16, `rainTicks` 40 |
| 1 | `fire_arrow` | 110 | `chargeTime` 30 | damage 12, range 26, speed 2.2, `explosionRadius` 3 |
| 2 | `slash_wave` | 165 | `chargeTime` 22 | damage 12, range 24, width 2.4, speed 1.4 |
| 2 | `fire_arrow` | 95 | `chargeTime` 26 | damage 12, range 24, speed 2.4, `explosionRadius` 2.5 |
| 2 | `summon_minions` | 460 | taunt | 2 blaze, `maxAlive` 4, radius 7 |
| 3 | `meteor` | 260 | fall from height 28 | 4 fireballs |
| 3 | `fire_arrow` | 85 | `chargeTime` 24 | damage 15, range 28, speed 2.6, `explosionRadius` 3 |
| 3 | `summon_minions` | 520 | taunt | 3 blaze, `maxAlive` 6, radius 8 |

Phase 2 stops the retreat and adds a wave that punishes standing in the open;
phase 3 turns the arena into a barrage. Adds only appear after 60%, so the first
phase is a clean duel.

### Green: Lord Pumpkinhead

| Phase | Ability | `cooldownTicks` | Telegraph | Numbers |
| --- | --- | --- | --- | --- |
| 1 | `summon_minions` | 200 | taunt | 3 pumpkin spirit `maxAlive` 6, 1 bone imp `maxAlive` 2 |
| 1 | `gravity_well` | 340 | lift + `duration` 36 | radius 10, `pullStrength` 0.6, levitation 1, impact damage 6 |
| 2 | `sacrifice_minion` | 320 | taunt, add count | 2 adds, damage 8, `explosionRadius` 3, heal 24, `searchRadius` 14 |
| 2 | `summon_minions` | 170 | taunt | 4 pumpkin spirit `maxAlive` 8, 2 bone imp `maxAlive` 4 |
| 2 | `pull` | 300 | `duration` 30 | radius 12, strength 0.9 |
| 3 | `summon_minions` | 150 | taunt | 5 pumpkin spirit `maxAlive` 9, 2 bone imp `maxAlive` 4 |
| 3 | `fear_burst` | 280 | `windupTicks` 26 | damage 8, radius 9, knockback 1.4, darkness 80, slowness 100, weakness 80 |
| 3 | `sacrifice_minion` | 300 | taunt, add count | 2 adds, damage 10, `explosionRadius` 3.5, heal 20, `searchRadius` 16 |

Phase 2 is the mechanical change: the boss eats its own adds for 24 health each, so
leaving them alive heals it, and leaving none alive wastes the ability. Its arena is
the smallest (32) because the pull only matters if the player cannot leave.

### Blue: Void Blossom

| Phase | Ability | `cooldownTicks` | Telegraph | Numbers |
| --- | --- | --- | --- | --- |
| 1 | `potion_field` | 300 | thrown, `throwSpeed` 0.9 | weakness 0, `fieldRadius` 6, `fieldDuration` 120, `applyInterval` 40, damage 3 |
| 1 | `tracking_orb` | 260 | slow orbs, `fireRate` 40 | damage 6, `duration` 160, speed 1.2, range 22 |
| 2 | `curse_bomb` | 300 | `markTicks` 55 | damage 12, `blastRadius` 4, `targetRadius` 22, 2 targets |
| 2 | `teleport` | 200 | taunt | 8-14 blocks |
| 2 | `tracking_orb` | 220 | `fireRate` 34 | damage 7, speed 1.3, range 24 |
| 2 | `summon_minions` | 480 | taunt | 2 cave spider, `maxAlive` 4 |
| 3 | `singularity_cannon` | 340 | `chargeTime` 44 | damage 18, range 36, `beamWidth` 2, `beamSpeed` 2.2 |
| 3 | `curse_bomb` | 280 | `markTicks` 45 | damage 14, `blastRadius` 4.5, `targetRadius` 24 |
| 3 | `tracking_orb` | 190 | `fireRate` 30 | damage 8, speed 1.4, range 26 |

Its only homing attack is the orb, and it is the lowest damage in the pack's four
fights; the real cost of the phase 1 field is the weakness, not the chip damage.
Phase 3 adds a 44-tick charged line cannon, which is the longest cast window
available and the reason nothing here is a surprise hit.

### Purple: Ender Guardian

| Phase | Ability | `cooldownTicks` | Telegraph | Numbers |
| --- | --- | --- | --- | --- |
| 1 | `slam` | 200 | `windupTicks` 26 | damage 14, radius 5.5, knockback 1.6, `teleportRange` 8 |
| 1 | `shockwave` | 280 | `windupTicks` 30 | damage 9, 2 waves, `waveSpeed` 0.4, `maxRadius` 12 |
| 2 | `shield` | 360 | taunt | `durationTicks` 100, `damageReduction` 0.45 |
| 2 | `sonic_boom` | 260 | `chargeTime` 34 | damage 15, radius 18, cone 80, knockback 1.4 |
| 2 | `slam` | 180 | `windupTicks` 24 | damage 15, radius 6, knockback 1.7 |
| 2 | `summon_minions` | 480 | taunt | 2 endermaptera `maxAlive` 4, 1 shulker `maxAlive` 1 |
| 3 | `rift_cleave` | 300 | `windupTicks` 28 | damage 18, range 9, width 2.6, `lingerTicks` 10 |
| 3 | `sonic_boom` | 220 | `chargeTime` 28 | damage 18, radius 20, cone 90, knockback 1.6, darkness |
| 3 | `slam` | 160 | `windupTicks` 20 | damage 16, radius 6.5, knockback 1.8 |
| 3 | `summon_minions` | 440 | taunt | 3 endermaptera `maxAlive` 8, 2 shulker `maxAlive` 4 |

The shield is the phase 2 problem: 45% reduction for 100 ticks is a window to
reposition, not to trade. Phase 3 swaps the shockwave for the cleave and drops every
windup by 4-8 ticks, which is the only place the fight gets faster rather than louder.

### The balance target

All four bosses are tuned to the same effective health per build, so no class is
locked out of the ritual. Effective health is
`health / (1 - armor/25) / protection`, with `protection` averaged across the three
phases by health share (40% / 30% / 30%).

| Boss | Melee build | Ranged build | Caster build |
| --- | --- | --- | --- |
| red | 1716 eHP, ~156 s | 1706 eHP, ~162 s | 1576 eHP, ~155 s |
| green | 1571 eHP, ~143 s | 1604 eHP, ~153 s | 1639 eHP, ~161 s |
| blue | 1712 eHP, ~156 s | 1615 eHP, ~154 s | 1649 eHP, ~162 s |
| purple | 1606 eHP, ~146 s | 1538 eHP, ~147 s | 1597 eHP, ~157 s |

Time to kill assumes a mid-game build of that class sustains 11.0 (melee), 10.5
(ranged) and 10.2 (caster) effective damage per second on a boss after dodge uptime.
That assumption is the weak link in the table: it is an estimate, not a measurement.
The numbers are a first pass and have **not** been playtested. Every figure above
matches its JSON; the TTK column is the one to correct after the first real fights.

### What the schema cannot express here

- **No per-phase movement.** `movement` is per boss only, so the sniper cannot become
  a bruiser at 30% health and the caster cannot stop strafing. The phase change has to
  come from the ability list and protection instead.
- **No charge time on `meteor`.** The tell is the fall from `height`; it has no
  `chargeTime` key, so the red phase 3 barrage is telegraphed by distance only.
- **No cast window on `sacrifice_minion`.** The tell is the minion being consumed, not
  a windup; its damage is deliberately low (8-10) and the explosion radius small so a
  missed read is survivable.
- **`spawnLimits.maxAlive` is the boss cap, not the add cap.** Add caps live in
  `phases[].minions[].maxAlive`; both are 1 at boss level here.
- **`phases[].shield` pylons are not used.** The pylon form needs a custom minion
  definition in `config/fiw_bosses/minions/`, which the pack does not ship. The
  `shield` ability (flat damage reduction) is used instead.
- **No per-phase boss bar in Fiw Bosses.** The bar colour and overlay are per boss
  and phase changes are announced by `transitionMessage` only. The reborn dragon's
  phase bar is drawn by `sighmonk_bosses` 1.5.0 on the client, not by Fiw.
- **`minionsOnReset`, `rages` and `antiCheese`** exist in the mod but are not set in
  these four files.

## The End island

The central island is rebuilt by **YUNG's Better End Island**
(`yungs-better-end-island`, 1.21.1 NeoForge `3.1.2`). It replaces the flat disc
and the plain pillars with a designed arena and changes how the fight starts. The
pack already ships YUNG's API and seven other YUNG structures, so nothing else was
needed.

EDF Remastered still owns the first dragon: the Better End Island layout changes
the terrain, not the dragon entity, so the scoreboards and the Mad phase keep
working. The `sighmonk-bosses` ritual runs on top of both, and the Ender Dragon Reborn
keeps the island as its arena.

## Tuning

| Mod | File | What it controls |
| --- | --- | --- |
| Cataclysm | `config/cataclysm-common.toml` | per-boss `combat_config.health_multiplier`, `attack_multiplier`, `damage_cap` |
| Mowzie's | Mowzie's server config | per-boss `combat_config.health_multiplier`, `attack_multiplier` |
| BOMD | BOMD common config | per-boss `health`, `armor`, `attack` |
| Iron's Spells | `config/irons_spellbooks-server.toml` | `["Boss Config".*]` `additionalHealth`, `additionalAttackDamage`, `additionalSpellPower` |
| Ender Dragon | `config/endfight` scoreboards | `DragonHealth`, `DivisionConstant`, Mad threshold |
| Final dragon (WIP) | `wip/config/fiw_bosses/bosses/sighmonk_ender_dragon_reborn.json` | health, armor, damage, phases, abilities, minions, loot, `tier_2`-`tier_12` multipliers |
| Playtest dragon | `kubejs/server_scripts/sighmonk_playtest.js` | trophy recipes, the real dragon's per-tier health, damage, scale and speed |
| Apocalypse bosses | `wip/config/fiw_bosses/bosses/sighmonk_apocalypse_*.json` | the four sigil bosses, their guaranteed cores and the tuning in [The apocalypse encounters](#the-apocalypse-encounters); staged, not shipped in the playtest build |
| Playtest dragon | `config/fiw_bosses/bosses/playtest_reborn_shim.json` | the Fiw shim the ritual spawns before KubeJS swaps in a real, buffed Ender Dragon |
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

Steps 6-10 cover the custom apocalypse and Reborn content. They only apply after
`.\scripts\playtest.ps1 -Disable`; the playtest build uses the trophy ritual
described in [playtest.md](playtest.md) instead.

1. Open a dungeon, mineshaft or igloo chest: no End Remastered eye.
2. Kill one eye boss: exactly one eye item appears; check it in co-op with two
   players.
3. Use `/eyeconfig simulate` and the `eyeconfig` debug log if a chest still has an
   eye.
4. Open the End portal with twelve different eyes.
5. Kill the first dragon: EDF health bar, Mad phase and miniboss.
6. Craft one sigil from an eye and use it: the matching apocalypse boss spawns,
   and its core drops on death. Fight all four and check the phase transitions and
   telegraphs against [The apocalypse encounters](#the-apocalypse-encounters); that
   table is the first pass, and the fight lengths it predicts are the first thing to
   re-measure.
7. Craft the four Dragon Crystals and place one colour on each of the four
   bedrock pedestals inside the Better End Island tower (eight blocks out from the
   exit portal, surface three blocks above the portal block): the portal closes, the
   tower crystals return one by one, Ender Dragon Reborn spawns with its own boss
   bar, `The End... Again...` is granted to nearby players and the four custom
   crystals disappear. `logs/latest.log` shows the ritual, pedestal and tier lines.
8. Try placing a crystal on dirt in the End: it breaks with a hint. Place one on
   bedrock/obsidian away from a pedestal: it stays and warns that it will not count.
   Place four different colours off-anchor: all four stay and the "probably in the
   wrong place" message appears.
9. Place four vanilla end crystals on the four bedrock anchors inside the Better
   End Island tower: a normal Ender Dragon respawns and no reborn boss appears. In
   the playtest build the placement is refused instead.
10. Kill the final boss: the portal reopens, `bosses_final_dragon` and
    `bosses_final_dragon_repeat` complete in the Bosses chapter and every nearby
    player can claim their tokens. No skill points are granted. Respawn it and
    confirm the next spawn uses `tier 2`.
11. Run `/boss validate`; it reports any Fiw Bosses JSON problem.
12. Run `/place structure sighmonk:wither_mausoleum` and check the capsule, the
   single skull and the two snapped-off necks; details in
   [boss-arenas.md](boss-arenas.md).
13. Run `/sighmonk locate` and confirm all sixteen structures are found.
14. Craft a `sighmonk:summon_*` item, right-click it: the boss spawns and the item
    is consumed. Right-click a second copy while the first boss is alive: the
    second item is not consumed and the boss is not duplicated. In the non-playtest
    state craft one `sighmonk:summon_apocalypse_<colour>` item and confirm Fiw
    Bosses spawns the matching apocalypse boss.



