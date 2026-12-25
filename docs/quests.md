# Quest outline

Design document for the quest layer of the pack. It is an outline, not content:
the chapter files, ids and rewards described here are what the follow-up issues
implement.

## Goals

- Give a new player a spine to follow without turning the pack into a checklist.
- Point at content that already exists in the pack: Pufferfish Skills (Summoner),
  Iron's Spells, Apotheosis, L_Ender's Cataclysm, Mowzie's Mobs, Bosses of Mass
  Destruction, Create, Alex's Caves, End Remastered, Waystones, Sophisticated
  Backpacks and Relics.
- Never gate vanilla progress behind a quest; quests unlock convenience and power,
  not the ability to play.
- Rewards stay modest: two skill tokens, experience, one or two themed items. No reward
  may skip a boss or hand out end-game gear.

## Shape

Seven chapters, unlocked in order, plus two optional side chapters. Every chapter has a
handful of story beats plus a "mastery" objective that sends the player back into
the world instead of the UI.

| Chapter | Level band | Theme | Gate to next chapter |
| --- | --- | --- | --- |
| 1. Awakening | 0-10 | survive, settle, pick a class | a class gate bought in Draconic Legacy after the Adventurer capstone |
| 2. Hearth and Trade | 10-20 | villages, Waystones, first villagers, first trades | a Waystone network of three stones |
| 3. Beneath the Stone | 20-35 | Alex's Caves, Apotheosis enchanting, first dungeon boss | one Cataclysm or BOMD boss defeated |
| 3b. Bosses (Eye Hunt) | 20-65 | sixteen eye bosses, twelve different eyes | End portal opened |
| 4. The Burning Gate | 35-50 | Nether, Incendium, Apothic spawners, blade of the Nether | Nether boss defeated |
| 5. The Long Night | 50-65 | End Remastered eyes, elytra, shulkers | first dragon defeated in Bosses |
| 6. Mastery | 65+ | Create industry, Cataclysm finale, Gateways, relic hunt | none, endless |
| Side. Tutorials | any | backpack, spyglass, spell book, keybinds | none |
| Side. Collector | any | Relics, Artifacts, Apotheosis affixes | none |

In the quest book the `Tutorials` tab is first. Heracles reads the tab order from
`config/heracles/groups.txt`; the auto-pin order in
`kubejs/server_scripts/sighmonk_quest_hud.js` deliberately keeps the side chapters
last so the HUD follows the main route.

## Chapter contents

Each entry is one quest: `id` is stable forever, the objective is what the player
does, the reward is what they get.

### 1. Awakening

| id | Objective | Reward |
| --- | --- | --- |
| `awakening_survive` | survive the first night (sleep in a bed) | 2 skill tokens |
| `awakening_gather` | 64 cobblestone, 32 logs, 16 coal | 2 skill tokens, 8 bread |
| `awakening_claim` | place and use a bed, a chest and a crafting table | 2 skill tokens, Evocation upgrade orb, 16 torches |
| `awakening_class` | finish the Adventurer tree, then buy a class gate in Draconic Legacy | 2 skill tokens |
| `awakening_first_summon` | summon your first familiar | 2 skill tokens, 5 levels |
| `awakening_spell` | cast a spell from Iron's Spellbooks | 2 skill tokens, Summon Vex scroll |

Chapter 1 keeps the class-pick step on the `sighmonk_pick_class` dummy. The Adventurer
tree's **Choose Your Path** node grants the first Draconic Legacy point; the dragon
tree then offers four class gates (Melee, Ranger, Summoner, Arcanist), and any of them
completes `awakening_class` and `tutorial_skills`. Each class gate also has a training
gate behind it for the second discipline, so every class costs two Draconic Legacy
points in total. Dragon kills no longer pay those points; they come from the repeatable
`bosses_final_dragon_repeat` quest tokens and, once the mod ships, from
`sighmonk_tokens:dragon_token`.

### Side. Tutorials

`config/heracles/quests/tutorials/`, group `Tutorials`. Every quest is
`hidden: LOCKED`, so the whole side chapter is on the map from the first join, and
every task is a plain "obtain this item", so progress is recorded before the player
even finds the quest book. Rewards keep the tutorial tone: experience levels plus the
same two skill tokens every other quest pays, so the side chapter still feeds the
Adventurer, class and subclass trees.

| id | Objective | Reward |
| --- | --- | --- |
| `tutorial_backpack` | obtain a Sophisticated Backpack, open it with Shift+E | 2 levels, 2 skill tokens |
| `tutorial_spyglass` | obtain a spyglass, zoom with `` ` `` | 2 levels, 2 skill tokens |
| `tutorial_spellbook` | obtain any Iron's Spells spell book (`#curios:spellbook`), equip it on G | 2 levels, 2 skill tokens |
| `tutorial_curios` | obtain a curio (`#curios:curio`), equip it on G | 2 levels, 2 skill tokens |
| `tutorial_skills` | open the skills screen with K, finish Adventurer and buy a class gate in Draconic Legacy | 2 levels, 2 skill tokens |
| `tutorial_waystones` | activate a Waystone and read the Xaero map with M/U/B | 2 levels, 2 skill tokens |
| `tutorial_jade_emi` | pick up an item, then inspect a block with Jade and open EMI with E | 2 levels, 2 skill tokens |

The last two tutorials have no server-side keybind signal. `tutorial_skills` reuses
the `sighmonk_pick_class` dummy that the dragon tree sets on any class choice, and
`tutorial_jade_emi` completes on the first item pickup through the quest bridge.
Both are informational cards; neither gates anything.

The quest text quotes keybinds from `config/defaultoptions/keybindings.txt`; change the
binding there and the text has to change with it.

### 2. Hearth and Trade

| id | Objective | Reward |
| --- | --- | --- |
| `hearth_village` | enter two villages in different lands and talk to three named villagers | 2 skill tokens |
| `hearth_trade` | complete ten trades | 2 skill tokens, 8 emeralds |
| `hearth_waystone` | activate a Waystone | 2 warp stones, 2 skill tokens |
| `hearth_network` | activate three Waystones and link them | 3 warp scrolls, 2 skill tokens |
| `hearth_guard` | defend a village during a raid | Guard banner, 2 skill tokens |
| `hearth_cure` | cure a zombie villager | 2 skill tokens, golden apple |

### 3. Beneath the Stone

| id | Objective | Reward |
| --- | --- | --- |
| `stone_cave` | visit three Alex's Caves biomes | 2 skill tokens, night vision potion |
| `stone_enchant` | reach Apotheosis enchanting level 30 on one item | 2 skill tokens, Apothic Enchanting tome |
| `stone_loot` | open twenty Lootr chests | 2 skill tokens, Loot Journal |
| `stone_first_boss` | defeat a BOMD or Mowzie's boss | 2 skill tokens, boss trophy |
| `stone_spawner` | convert a spawner with Apothic Spawners | 2 skill tokens, spawner upgrade |

### 4. The Burning Gate

| id | Objective | Reward |
| --- | --- | --- |
| `nether_portal` | build and enter a Nether portal | 2 skill tokens |
| `nether_fortress` | reach a Nether fortress | 2 skill tokens, fire resistance potion |
| `nether_blaze` | collect twelve blaze rods | 2 skill tokens, blaze burner |
| `nether_incendium` | find an Incendium structure | 2 skill tokens, Incendium map |
| `nether_boss` | defeat the Nether boss of Cataclysm | 2 skill tokens, Cataclysm weapon |

### 5. The Long Night

| id | Objective | Reward |
| --- | --- | --- |
| `end_eyes` | collect 12 different End Remastered eyes | 2 skill tokens, End Remastered journal |
| `end_stronghold` | locate a stronghold | 2 skill tokens, 16 ender pearls |
| `end_elytra` | obtain an elytra | 2 skill tokens, firework stack |
| `end_shulker` | bring back a shulker box | 2 skill tokens, shulker shell |

The first Ender Dragon kill lives in `bosses_first_dragon`, not here: the Bosses
chapter owns every boss kill, and The Long Night only covers the End route.

### Bosses (Eye Hunt)

The shipped chapter is `config/heracles/quests/bosses/`. No boss quest has a
dependency and every one is `hidden: LOCKED`, so the whole route is drawn and a
kill counts the moment it happens; the positions on the quest map show the
recommended route. The real gate
is the twelve different eyes accepted by End Remastered, not a quest dependency.

`bosses_start` is an optional intro that completes on
`minecraft:story/mine_diamond`. The eighteen boss cards use `heracles:dummy`, fired
for nearby players by `sighmonk_bosses.js`, so a co-op kill credits everyone and a
summon can land the final hit.

| id | Boss | Eye | Reward |
| --- | --- | --- | --- |
| `bosses_wroughtnaut` | Ferrous Wroughtnaut | Lost Eye | 1 XP level, 2 skill tokens |
| `bosses_night_lich` | Night Lich | Undead Eye | 1 XP level, 2 skill tokens |
| `bosses_dead_king` | The Dead King | Magical Eye | 1 XP level, 2 skill tokens |
| `bosses_umvuthi` | Umvuthi | Evil Eye | 1 XP level, 2 skill tokens |
| `bosses_frostmaw` | Frostmaw | Cold Eye | 1 XP level, 2 skill tokens |
| `bosses_sculptor` | Tongbi the Sculptor | Cryptic Eye | 1 XP level, 2 skill tokens |
| `bosses_invoker` | Invoker | Witch Eye | 1 XP level, 2 skill tokens |
| `bosses_monstrosity` | Netherite Monstrosity | Cursed Eye | 1 XP level, 2 skill tokens |
| `bosses_ignis` | Ignis | Nether Eye | 1 XP level, 2 skill tokens |
| `bosses_wither` | The Wither | Wither Eye | 1 XP level, 2 skill tokens |
| `bosses_harbinger` | The Harbinger | Rogue Eye | 1 XP level, 2 skill tokens |
| `bosses_ancient_remnant` | Ancient Remnant | Old Eye | 1 XP level, 2 skill tokens |
| `bosses_luxtructosaurus` | Luxtructosaurus | Exotic Eye | 1 XP level, 2 skill tokens |
| `bosses_maledictus` | Maledictus | Corrupted Eye | 1 XP level, 2 skill tokens |
| `bosses_scylla` | Scylla | Guardian Eye | 1 XP level, 2 skill tokens |
| `bosses_leviathan` | The Leviathan | Black Eye | 1 XP level, 2 skill tokens |
| `bosses_twelve_eyes` | enter the End with twelve different eyes | - | 3 XP levels, 2 skill tokens |
| `bosses_first_dragon` | first Ender Dragon (EDF Remastered) | - | 5 XP levels, 2 skill tokens, dragon head |
| `bosses_ender_guardian` | Ender Guardian (optional) | - | 2 XP levels, 2 skill tokens |
| `bosses_obsidilith` | Obsidilith (optional) | - | 2 XP levels, 2 skill tokens |
| `bosses_ritual` | the four apocalypse bosses | - | 3 XP levels, 2 skill tokens |
| `bosses_final_dragon` | Ender Dragon Reborn (custom) | - | 5 XP levels, 2 skill tokens |
| `bosses_final_dragon_repeat` | kill the Ender Dragon Reborn again (repeatable) | - | 4 skill tokens |

`bosses_twelve_eyes` uses `heracles:changed_dimension` from Overworld to the End;
the portal itself enforces the twelve distinct eyes. `bosses_final_dragon` uses a
`heracles:dummy` value, because the final boss is a Fiw Bosses entity rather than
a vanilla ender dragon. Fiw Bosses runs
`execute at {x} {y} {z} as @a[distance=..64] run heracles dummy
sighmonk_final_dragon` on death, so every nearby player gets credit even when a
summon dealt the damage.

### 6. Mastery

| id | Objective | Reward |
| --- | --- | --- |
| `mastery_alloy` | craft andesite alloy | 2 levels, 2 skill tokens, 16 andesite alloy |
| `mastery_rotation` | build a water wheel | 2 levels, 2 skill tokens, 4 cogwheels |
| `mastery_create` | build a working Create contraption | 2 skill tokens, andesite alloy stack |
| `mastery_deployer` | build a deployer | 3 levels, 2 skill tokens, a brass hand |
| `mastery_crushing` | build crushing wheels | 3 levels, 2 skill tokens, 2 builders' teas |
| `mastery_factory` | produce 1000 of one Create item per hour | 2 skill tokens, factory blueprint |
| `mastery_gateway` | clear a Gateways to Eternity wave | 2 skill tokens |
| `mastery_cataclysm` | defeat the Cataclysm finale | 2 skill tokens, Cataclysm relic |
| `mastery_summoner` | unlock the Summoner shared nodes and one branch | 2 skill tokens, Summoner cape |

The Create quests form an optional teaching chain: alloy, rotation, press, deployer,
crushing, factory. Nothing depends on them and they gate nothing, so a player who
never builds a machine simply skips four quest payouts; every step pays the default
two skill tokens plus its experience levels and items.

### Side. Collector

| id | Objective | Reward |
| --- | --- | --- |
| `collector_relic` | find five Relics | 2 skill tokens |
| `collector_artifact` | collect ten Artifacts | 2 skill tokens |
| `collector_apotheosis` | roll a mythic affix | 2 skill tokens |

## Reward rules

- Every quest pays two skill tokens, spent through Pufferfish Skills so the tree
  stays the single progression system. The only exception is
  `bosses_final_dragon_repeat`, which pays four because it is repeatable.
- Item rewards must be obtainable elsewhere in the pack. A quest may save time, it
  may not be the only source of a powerful item.
- Experience rewards are capped at five levels per quest so death stays painful
  (see [config.md](config.md)).
- No reward gives a boss drop, an elytra or an end-game weapon before its chapter.

## Implementation notes

- Quest ids are permanent, exactly like Pufferfish skill ids: renaming an id loses
  player progress. Retire an id by adding a new one.
- The engine is **Odyssey Quests** (`heracles`, Modrinth `lo90fZoB`), already in the
  pack. It stores quests as JSON under `config/heracles/quests/`, plus
  `groups.txt` and `group_settings.json` in the same folder, and the same tree can be
  authored with its in-game editor. Every quest file the pack ships must be
  committed under `config/heracles/` so it reaches players through the sync.
- **The id is the file name.** Heracles reads `quests/<group>/<id>.json` and keeps
  only `Path.getFileName()` up to the first dot, and `Quest.CODEC` has no `id`
  field. The group folder is only organisation: `quests/awakening/awakening_survive.json`
  loads as `awakening_survive`. A slash cannot appear in a file name, so the
  outline's `chapter/beat` form is impossible. Use `<chapter>_<beat>` instead:
  `awakening_survive`, `hearth_village`, `stone_cave`, `nether_boss`, `end_elytra`,
  `mastery_create`, `collector_relic`. The outline above already uses this form.
- The issue *Choose the quest engine* (#41) is therefore closed by decision: content
  work goes into chapters, not into an engine comparison.
- Chapters map one-to-one to `config/heracles/quests/<chapter>/` folders so a chapter
  can be reviewed and merged alone.
- Each chapter needs a smoke test: a fresh world, `/give` the prerequisites, walk
  the chapter, confirm no quest is stuck on an item the pack cannot produce.
- **Never gate a kill, a visit or an interaction.** Heracles only records task
  progress for an unlocked quest, so a quest behind a dependency silently drops
  the kill or the visit and the player has to repeat it. Action quests carry no
  `dependencies`; only narrative prerequisites may chain, and they must be a quest
  the player can finish at any time.
- **Every quest is `hidden: LOCKED`.** `LOCKED` is the Heracles value that is
  never hidden, so the map shows the whole route, every dependency arrow is
  drawn, and the opening camera can be centred on the chapter (see
  [Quest map layout](#quest-map-layout)).
- **`title` and `subtitle` are JSON text wrapped in a JSON string.** Heracles
  decodes them with `ComponentSerialization.FLAT_CODEC`, which parses the field
  value as JSON. A plain `"title": "Answer the Call"` stops parsing at the first
  space, the field falls back to its default, and the card shows *New Quest*.
  Write `"title": "\"Answer the Call\""`; the in-game editor saves the same
  form. A single-word title only looks right because lenient JSON parses it.
- Rewards may not depend on `side`: a server must be able to grant everything a
  client-only mod would have shown.

### Quest book settings

`heracles_options.json` at the pack root is the client-side quest book settings.
It ships `showTutorial: false`, so a fresh instance opens the book without the
tutorial overlay; `config/paxi/datapacks/sighmonk-quest-data/` holds the structure
tags the quests match against.

### Quest map layout

Odyssey Quests 2.0.3 has a centring bug: `OffsetBounds.center` stores
`(maxX - minX) / 2` instead of `-(maxX + minX) / 2`, so a chapter laid out from
`(0, 0)` opens with its top-left corner at the screen centre. The pack compensates
in data, not code:

- every chapter is drawn on a landscape grid: `192 x 192` for story chapters
  (3 columns x 2 rows, snake order), `96 x 192` for Bosses (8 columns x 3 rows),
  one row for Collector, a `72 x 72` grid for Tutorials and a `96 x 96` grid for
  The Long Night;
- every group is translated so the maximum x and y of its quest positions are
  exactly `-100`, which is where the buggy offset puts the chapter centre;
- every quest is `hidden: LOCKED`, so the visible bounding box is always the whole
  chapter and the camera lands on the same centre whenever Heracles re-centres:
  on a fresh client and after switching chapters.

The result is 408 x 216 px for story chapters, 168 x 168 for Tutorials,
120 x 120 for The Long Night and 696 x 408 for Bosses, all inside the 720 x 527
quest pane at GUI scale 2. When Odyssey Quests fixes the offset, remove the
translations and re-centre the grids; until then, a new quest must keep the
group's maximum corner at `(-100, -100)`.

Odyssey Quests 2.0.3 hit-tests quest nodes against unzoomed coordinates. If a node
shows no tooltip, the map is zoomed: hold `Ctrl` and scroll until the zoom is back
at 1.0, or restart the client. The Tutorials grid is compact so it fits at zoom
1.0 even on GUI scale 3 and 4, which removes the need to zoom out for that chapter.

Dependency arrows are drawn only between quests of the same group. The two
cross-chapter gates (`hearth_village` -> `awakening_spell`,
`stone_cave` -> `hearth_network`) are real dependencies but have no arrow.

### Tracking a quest

Heracles pins quests to a HUD overlay. The pack ships
`kubejs/server_scripts/sighmonk_quest_hud.js`, which pins the active quest for
you: the deepest available, incomplete quest of the current chapter, so the main
route wins over side branches, following the chapter order Awakening, Hearth and
Trade, Beneath the Stone, The Burning Gate, The Long Night, Mastery, then the side
chapters. The pin moves on when the tracked quest completes; a manual pin is never
overwritten.

Manual control still works:

- open the book with `J`, select a quest and use its pin button, or
- run `/heracles pin <quest-id>` (for example `/heracles pin bosses_first_dragon`);
- the pinned list is drawn on screen and can be moved; `/heracles pin <quest-id>`
  again unpins it. It ships in the left-quarter slot (`pinnedIndex: 1`), so the
  top-left corner stays free for the status-effect icons.

Pinning is server-synced, so it survives a relog and works on a dedicated server.
There is no keybind for it by default; `J` only opens the book.

### Skill token rewards

Quest rewards hand out `sighmonk_tokens:skill_token` items through the
`heracles:item` reward type:

```json
"points": {
  "type": "heracles:item",
  "title": "2 Skill Tokens",
  "icon": { "type": "heracles:item", "item": { "id": "sighmonk_tokens:skill_token" } },
  "item": { "id": "sighmonk_tokens:skill_token", "count": 2 }
}
```

The item comes from the `sighmonk-tokens` mod. Right-clicking it opens a menu that
lists `base` and every class and subclass tree the player has unlocked, with a slider
capped at `min(held tokens, Category.getPointsLeft)`. The server re-checks the amount,
consumes the tokens and calls `Category.addPoints`, so a token never lands in a full
tree and a forged packet changes nothing. Draconic Legacy points stay dragon-only: this
token never lists `dragon` and cannot buy a class gate, while the
`sighmonk_tokens:dragon_token` lists only `dragon` and is refused everywhere else.
`autoClaimRewards: false` on every quest: a completed quest lists its rewards in
the Rewards tab as Available, and the player clicks each one to claim it. Odyssey
Quests 2.0.3 has no claim-all button, so this is one click per reward.

### Advancement cycle

The `Advancements` chapter has one repeatable quest, `adv_cycle`. It has no
dependencies, so it is the chapter root and visible from the first join. The card
asks for 25 displayed advancements and pays two skill tokens; its second reward runs
`sighmonk_advancements claim_cycle`, which resets the cycle.

The old fixed chain `adv_01`-`adv_20` (thresholds 5, 15, 30 ... 855) is retired.
Its ids are not reused for other quests, because Heracles stores player progress by
quest id.

The task is a `heracles:stat` on `sighmonk_advancements:advancement_cycle`, with
`target` 25. Heracles formats a stat task as `current/target`, so the card reads
`3/25` instead of a lifetime total.

The quest sets `individual_progress: true`, so Heracles keeps its task progress per
player instead of syncing or copying it to party members. The counter's persistent
data and the published custom stat are already stored per UUID, so every player has
their own counter and cycle.

The stat and the counter live in `sighmonk-advancements` (`ModStats`,
`AdvancementCounter`), not in a script. The mod registers the id in
`minecraft:custom_stat` with a `DeferredRegister`, increments the count on every
displayed advancement, keeps the total in the player's persistent data, seeds it from
the player's existing advancements on first join, and publishes it on each
advancement, on login, every 200 ticks and with a full recount every 1200 ticks that
only ever raises the value. Writing the stat is silent, so the mod then awards it with
a delta of zero; that runs the `ServerPlayer#awardStat` hook Heracles listens to. The
timer is what completes the next cycle after the reward is claimed even if no new
advancement is earned in that moment.

That replaces the KubeJS version of this counter: publishing the stat from a script
failed with a `NullPointerException` inside `Stat`'s constructor, because the id never
reached `BuiltInRegistries.CUSTOM_STAT` through the script bridge, and the failure was
only logged once.

`adv_cycle` publishes `min(total - claimed × 25, 25)`, so the card always shows
`n / 25` rather than a lifetime total. The claim baseline starts at zero, so the
first 25 displayed advancements count from the first one the player earns.

The command refuses unless a full block is banked, so a double click, a relog or a
rejoin cannot pay the same 25 advancements twice. Heracles resets the task on claim,
and because the command publishes `0` in the same tick, the card cannot re-complete
itself.

Debug commands for a test world:

```mcfunction
# points in the Adventurer pool
/puffish_skills points add @s base 5
/puffish_skills points set @s base 20

# reset one tree
/puffish_skills skills reset @s melee

# grant a token stack without playing
/give @s sighmonk_tokens:skill_token 5

# advance the hunter counter without playing
/advancement grant @s only minecraft:adventure/kill_a_mob
```

### State bridges

Heracles has no task that reads Pufferfish, Iron's Spells or cumulative pickups.
The pack bridges that state with `heracles:dummy` tasks; `/heracles dummy <value>`
only progresses quests that are currently unlocked (`CompletableQuests`), so
dependencies stay honest. `sighmonk_quests.js` keeps a per-player counter for blaze
rods and andesite alloy in `persistentData`, so the two counting quests are not
limited to a full stack in the inventory at one moment. The advancement counter is
not a script any more: `sighmonk-advancements` keeps it and publishes the
`sighmonk_advancements:advancements` stat, which the cycle reads as a numeric
`current/target` (see the advancement cycle above).

| Value | Source | Quest |
| --- | --- | --- |
| `sighmonk_pick_class` | `puffish_skills:command` reward on every class gate in `dragon` | `awakening_class`, `tutorial_skills` |
| `sighmonk_pick_subclass` | `puffish_skills:command` reward on every class-tree choice | none |
| `sighmonk_awakened` | `puffish_skills:command` reward on the Adventurer **Choose Your Path** node | none |
| `sighmonk_pick_summoner` | the same reward on `root_summoner`; kept for older saves | none |
| `sighmonk_summon_cast` | `kubejs/server_scripts/sighmonk_awakening.js` on a summon spell | `awakening_first_summon` |
| `sighmonk_spell_cast` | the same script on any Iron's Spells cast | `awakening_spell` |
| `sighmonk_blaze_rods` | `kubejs/server_scripts/sighmonk_quests.js` on blaze rod pickups | `nether_blaze` |
| `sighmonk_factory_output` | the same script on `create:andesite_alloy` pickups | `mastery_factory` |
| `sighmonk_summoner_complete` | the same script reading Pufferfish `SkillsAPI` | `mastery_summoner` |
| `sighmonk_first_pickup` | the same script on the first item pickup | `tutorial_jade_emi` |

The Pufferfish command reward runs with `function-permission-level` (default `2`).
Do not lower it below `2`, or the class bridge stops working. The KubeJS bridge
depends on `irons_spells_js` (already pinned) for the `ISSEvents.spellOnCast`
event, and on `execute as` so `/heracles dummy` sees the player instead of the
server console.

### Chapter 1 status

Chapter 1 ships in `config/heracles/quests/awakening/` as six quests:
`awakening_survive` (bed advancement), `awakening_gather` (cobblestone, `#minecraft:logs`,
coal), `awakening_claim` (bed, chest and crafting table interactions),
`awakening_class` (a class gate), `awakening_first_summon` (summon spell) and
`awakening_spell` (any spell). `awakening_class` is a root because a fresh player
already has the starting point; `awakening_first_summon` also depends on
`awakening_claim`, so `awakening_spell` is the chapter gate. Chapter 2 (#43) hangs
its first quest off `awakening_spell`.

`block_interaction` fires when the block is used (chest opened, table used, bed
slept in), not when it is placed; the quest text asks for "place and use". A spell
or summon cast before the quest unlocks is ignored and can simply be repeated.

Smoke test in a fresh world:

1. Sleep in a bed, then gather 64 cobblestone, 32 logs and 16 coal.
2. Place and use a bed, a chest and a crafting table.
3. Open the skills screen with `K`, buy a class gate.
4. Cast `summon_vex` (or another summon spell), then any spell.
5. Confirm the chapter rewards give skill tokens. Spend 16 in the Adventurer tree,
   buy **Choose Your Path** and confirm Draconic Legacy gets 1 point. Buy a class gate
   and confirm the `sighmonk_class_*` tag is set and the token menu lists that class.
   Claim quests and allocate their tokens into the class tree; after 22 class points pick
   one subclass choice and confirm the `sighmonk_tree_*` tag is set. Confirm the other
   choice is unaffordable. Buy the class training gate in Draconic Legacy and confirm the
   other choice turns unlocked.
   Claim more quests and confirm both subclass trees grow by 1. Relog and confirm the
   values are still there. No step uses a player command.

### Chapter 2 status

Chapter 2 ships in `config/heracles/quests/hearthandtrade/` as six quests:
`hearth_village` (two disjoint village tags plus three villager interactions),
`hearth_trade` (ten trades), `hearth_waystone` (one activation), `hearth_network`
(three activations), `hearth_guard` (a pillager kill) and `hearth_cure` (the vanilla
cure advancement). `hearth_village` depends on `awakening_spell`; `hearth_trade` →
`hearth_waystone` → `hearth_network` is the main chain, and `hearth_guard` and
`hearth_cure` branch off `hearth_village`. `hearth_network` is the chapter gate for
#44.

Waystones registers the custom stat `waystones:waystone_activated` through Balm and
increments it on every new activation, so both Waystone quests use a plain
`heracles:stat` task; no KubeJS bridge is involved. The count is per activation, and
Waystones only activates a stone once per player, so three means three stones.

Two outline rewards do not exist as items and are substituted:

| Outline | Reality | Shipped reward |
| --- | --- | --- |
| Waystone Teleport Pets item | the mod is behaviour-only (no item or assets) | 3 `waystones:warp_scroll` |
| Guard Villagers banner | the mod has spawn eggs and a `guards_made` stat, no banner item | `minecraft:white_banner` |

`hearth_village` uses the vanilla `minecraft:talked_to_villager` stat, which counts
interactions, not distinct villagers. It carries two structure tasks instead of one.
`heracles:structure` in Heracles 2.0.3 is a record of `id`, `title`, `icon` and
`structures` only, backed by `BooleanTaskStorage`, so one task can only mean "entered
once" - there is no target or count field to make it mean "entered two different
ones". The two tasks therefore read two disjoint tags in the `sighmonk-quest-data`
datapack: `#sighmonk:villages_temperate` (plains, desert, savanna, badlands, beach,
jungle, swamp, dark forest, mushroom and underground villages) and
`#sighmonk:villages_cold` (snowy, taiga, mountain and festive villages). The older
`#sighmonk:villages` stays next to them as the union of `#minecraft:village` and
`#ctov:village` that other data reads; CTOV already injects its own villages into
`#minecraft:village`, so that tag remains the safety net for any village mod that
does not. Because no structure id sits in both new tags, one village satisfies at
most one task, so a player who spawns inside a village still has to travel.
Terralith's `fortified_village` and `fortified_desert_village` are in neither tag:
Terralith does not add them to `#minecraft:village`, so they were already outside
the old task and covering them is a separate change. `hearth_guard` counts a
pillager kill anywhere as the raid proxy; the quest text asks for a raid. Both are
the closest signals the engine can read without a new mod or script.

Smoke test in a fresh world:

1. Complete Awakening, then enter a temperate village and right-click three
   villagers. A village that only clears one structure task does not finish the
   quest.
2. Enter a second village from the other tag (snowy, taiga or mountain country) and
   confirm the quest finishes only now.
3. Trade ten times, activate a Waystone, then activate two more.
4. Kill a pillager during a raid and cure a zombie villager.
5. Confirm 12 skill tokens from the chapter and that `hearth_network` is complete;
   chapter 3 can then depend on it.

### Chapter 3 status

Chapter 3 ships in `config/heracles/quests/beneaththestone/` as five quests:
`stone_cave` (three Alex's Caves biomes), `stone_enchant` (Apotheosis level 30),
`stone_loot` (25 Lootr containers), `stone_spawner` (a spawner modifier) and
`stone_first_boss` (a BOMD or Mowzie's boss). `stone_cave` depends on
`hearth_network`; `stone_enchant` and `stone_loot` branch from it, `stone_spawner`
follows `stone_enchant`, and `stone_first_boss` is the capstone behind `stone_loot`.

The chapter leans on the advancements the three mods already ship, so no custom
counter or KubeJS bridge is involved:

| Quest | Signal |
| --- | --- |
| `stone_cave` | `heracles:biome` tasks for the six `alexscaves` biomes, wrapped in a `heracles:composite` with `amount: 3` |
| `stone_enchant` | `apothic_enchanting:30ench`, which fires on an enchant at level 30 or higher |
| `stone_loot` | `lootr:25loot`, Lootr's own 25-container milestone |
| `stone_spawner` | `apothic_spawners:modifier`, which fires when a spawner modifier is used on a spawner |
| `stone_first_boss` | `heracles:composite` with `amount: 1` over eight `kill_entity` tasks, so any one boss completes it |

Two outline numbers had to move to an existing signal:

| Outline | Reality | Shipped |
| --- | --- | --- |
| open twenty Lootr chests | Lootr exposes a 25-container advancement, not a counter | `lootr:25loot` |
| convert a spawner | Apothic Spawners modifies spawners in place; the advancement is "use a modifier" | `apothic_spawners:modifier` |

`stone_first_boss` is a single composite task, not eight tasks, so killing two
bosses cannot pay the reward twice.

Smoke test in a fresh world:

1. Enter any three Alex's Caves biomes.
2. Enchant one item at Apotheosis level 30, open 25 Lootr containers and apply a
   spawner modifier.
3. Kill one BOMD or Mowzie's boss.
4. Confirm 10 skill tokens from the chapter, then relog and confirm they persist.

### Bosses status

The Bosses chapter ships in `config/heracles/quests/bosses/` as twenty-four quests:
`bosses_start`, eighteen `heracles:dummy` boss quests, `bosses_twelve_eyes`,
`bosses_first_dragon`, `bosses_ritual`, `bosses_final_dragon` and the repeatable
`bosses_final_dragon_repeat`.

Every kill quest is a dummy, not `kill_entity`: Heracles credits a `kill_entity`
task only to the player who dealt the killing blow and never to a summon, so
`kubejs/server_scripts/sighmonk_bosses.js` fires the dummy for every player within
64 blocks of an eye boss and 128 blocks of the first dragon. Co-op and Summoner
kills count for the whole group.

**Playtest build.** The live `bosses_ritual`, `bosses_final_dragon` and
`bosses_final_dragon_repeat` are playtest variants: the ritual tracks the four
Cataclysm trophies (Ignis, Maledictus, Scylla, Ender Guardian) and the dragon
cards describe the real, tiered Ender Dragon. The custom-fight originals stay in
`wip/` and come back with `.\scripts\playtest.ps1 -Disable`.

Every boss quest is independent: no dependencies, `hidden: LOCKED`. Heracles
only records task progress for an unlocked quest, so a dependency chain would
silently swallow a kill made before the prerequisite was finished. The map
positions show the recommended route, while `docs/bosses.md` explains why the
route is ordered that way. Each boss node uses the eye it drops as its icon, and
the sixteen eyes sit in one wide grid with the End sequence after them, so the
chapter reads as one tree feeding the dragon.

`bosses_ritual` tracks the four bosses the ritual needs through the
`sighmonk_playtest_<color>` dummies the playtest script sets; the staged original
used `sighmonk_apocalypse_<color>` dummies from the custom Fiw fights.
`bosses_final_dragon` depends on `bosses_first_dragon` and `bosses_ritual`,
because the ritual and the first kill are genuine prerequisites; every other node
stays free.

The chapter does not require all sixteen kills: the End Remastered portal accepts
twelve different eyes, and `bosses_twelve_eyes` completes on entering the End.

`bosses_start` is an optional intro that uses the vanilla
`minecraft:story/mine_diamond` advancement and gates nothing. `bosses_twelve_eyes`
uses `changed_dimension`
(Overworld → End). `bosses_first_dragon` uses the `sighmonk_first_dragon` dummy,
fired for nearby players on an ordinary dragon death; `bosses_final_dragon` uses
the `sighmonk_final_dragon` dummy, fired by the playtest dragon death handler (or
by the custom boss reward command when the WIP content is restored).

Every boss quest pays the default 2 skill tokens on top of its XP: 1 level per boss,
3 for entering the End, and 5 for each dragon. `bosses_first_dragon` also pays the
dragon head. `bosses_final_dragon_repeat` is the repeatable bounty for the custom
Reborn dragon: its `heracles:dummy` task uses the same `sighmonk_final_dragon` value
as the one-time quest, and `repeatable: true` resets it after every claim, so each
later kill pays 4 more skill tokens plus the one
`sighmonk_tokens:dragon_token` that buys a Draconic Legacy gate.

### Chapter 4 status

Chapter 4 ships in `config/heracles/quests/burninggate/` as five quests:
`nether_portal` (enter the Nether), `nether_fortress` (find a fortress),
`nether_blaze` (twelve blaze rods), `nether_incendium` (find any Incendium
structure) and `nether_boss` (defeat Ignis). Every quest is `hidden: LOCKED` with
no dependencies, so a portal or a kill made before the player opens the book still
counts.

| Quest | Signal |
| --- | --- |
| `nether_portal` | `heracles:changed_dimension` Overworld → Nether |
| `nether_fortress` | `heracles:structure` `#betterfortresses:better_fortresses`, the tag YUNG's Better Nether Fortresses fills |
| `nether_blaze` | `heracles:dummy` `sighmonk_blaze_rods`, counted by `sighmonk_quests.js` across pickups |
| `nether_incendium` | `heracles:structure` `#sighmonk:incendium`, a tag over the nine Incendium structures |
| `nether_boss` | `heracles:kill_entity` `cataclysm:ignis` |

The outline's "Incendium map" does not exist as an item. The quest pays a
`minecraft:recovery_compass` instead, which is obtainable elsewhere and useful on
the way back. The boss reward is the only Cataclysm weapon in the chapter
(`cataclysm:black_steel_sword`).

Smoke test in a fresh world:

1. Light a Nether portal, step through, and find a fortress.
2. Pick up twelve blaze rods over several trips; the card completes on the twelfth
   pickup even if the rods were used or stored in between.
3. Enter any Incendium structure and kill Ignis.
4. Confirm 10 skill tokens from the chapter, then relog and confirm the rods counter
   did not reset.

### Chapter 5 status

Chapter 5 ships in `config/heracles/quests/longnight/` as four quests:
`end_eyes`, `end_stronghold`, `end_elytra` and `end_shulker`. All are
`hidden: LOCKED` with no dependencies. The first dragon kill is
`bosses_first_dragon` in the Bosses chapter.

| Quest | Signal |
| --- | --- |
| `end_eyes` | `heracles:composite` with `amount: 12` over sixteen `heracles:item` tasks, one per End Remastered eye |
| `end_stronghold` | `heracles:location` with a `minecraft:stronghold` structure predicate, which checks the structure pieces at the player's position, so flying above the surface does not count; Luki's Strongholds replaces the layout but keeps the vanilla structure id |
| `end_elytra` | `heracles:item` `minecraft:elytra` |
| `end_shulker` | `heracles:item` `#minecraft:shulker_boxes`, so any colour counts |

Each eye sub-task has `amount: 1`, so twelve duplicates cannot complete the quest;
only twelve different eye types can. The outline's "End Remastered journal" does
not exist as an item, so the quest pays eight ender pearls instead.

Smoke test in a fresh world:

1. Collect twelve different End Remastered eyes.
2. Locate a stronghold, defeat the remastered dragon, take an elytra from an End
   ship and bring back a shulker box.
3. Confirm 8 skill tokens from the chapter and that `end_eyes` needs exactly twelve
   distinct eyes.

### Chapter 6 status

Chapter 6 ships in `config/heracles/quests/mastery/` as five quests:
`mastery_create`, `mastery_factory`, `mastery_gateway`, `mastery_cataclysm` and
`mastery_summoner`. All are `hidden: LOCKED` with no dependencies.

| Quest | Signal |
| --- | --- |
| `mastery_create` | `heracles:advancement` `create:mechanical_press`, which fires when a Mechanical Press is built |
| `mastery_factory` | `heracles:dummy` `sighmonk_factory_output`, counted by `sighmonk_quests.js` from `create:andesite_alloy` pickups |
| `mastery_gateway` | `heracles:advancement` `sighmonk:finish_gateway`, backed by the `gateways:finish_gateway` trigger |
| `mastery_cataclysm` | `heracles:kill_entity` `cataclysm:maledictus`, the Frosted Prison finale |
| `mastery_summoner` | `heracles:dummy` `sighmonk_summoner_complete`, set only when `SkillsAPI` reports the shared Summoner nodes and one branch unlocked |

The factory outline asks for "1000 of one Create item per hour". Heracles and the
bridge have no rate window, so the shipped card is 1000 `create:andesite_alloy`
collected over time, not a one-off craft. The Summoner card reads the Pufferfish
tree directly; the dummy exists only to carry that state into Heracles, so a
command cannot satisfy the quest on its own. The outline's "Summoner cape" has no
item, so the reward is a red banner.

Smoke test in a fresh world:

1. Build a Mechanical Press and a line that produces andesite alloy.
2. Collect 1000 andesite alloy from the line.
3. Clear a Gateways wave, defeat Maledictus and unlock the shared Summoner nodes and one branch.
4. Confirm 18 skill tokens from the chapter, and that relogging does not reset the
   factory counter.

### Collector status

The Collector side chapter ships in `config/heracles/quests/collector/` as three
quests: `collector_relic`, `collector_artifact` and `collector_apotheosis`. All are
`hidden: LOCKED` with no dependencies, so the side chapter is independent of the
main route.

| Quest | Signal |
| --- | --- |
| `collector_relic` | `heracles:item` `#relics:relic`, amount 5 |
| `collector_artifact` | `heracles:item` `#artifacts:artifacts`, amount 10 |
| `collector_apotheosis` | `heracles:advancement` `sighmonk:mythic_affix`, a custom `inventory_changed` advancement using `apotheosis:item_with_rarity` with `rarities: ["apotheosis:mythic"]` |

Both item tasks read the main inventory, not the Curios slots, so the quest text
asks the player to keep the set in the inventory until the card completes. The
outline's "1 point each five relics" is shipped as one five-relic card because the
idempotent `points set` source cannot pay again on a repeat; the count itself is
the scaling.

The two custom advancements live in
`config/paxi/datapacks/sighmonk-quest-data/data/sighmonk/advancement/`. The
`#sighmonk:incendium` tag lives next to the existing `#sighmonk:villages` tag.
Both carry a `display` block even though they stay `hidden`. Heracles 2.0.3 builds
the task icon from `Advancement.display()` and calls `Optional.get()` on it, so an
advancement without a display crashes the client the moment its quest card opens.

Smoke test in a fresh world:

1. Hold five Relics and ten Artifacts in the inventory at the same time.
2. Roll or find one mythic Apotheosis item.
3. Confirm 6 skill tokens from the side chapter and that the Collector tab is visible
   without finishing any main chapter.

Smoke test in a fresh world:

1. Complete Hearth and Trade and mine a diamond.
2. Open the Bosses chapter and confirm the eighteen boss quests plus the three
   dragon/trophy cards are visible.
3. Kill one boss with two players nearby and confirm both complete the dummy card
   even if only one landed the killing blow; the eye still appears once.
4. Open the End portal with twelve different eyes and enter; confirm
   `bosses_twelve_eyes` completes.
5. Kill the first dragon; confirm `bosses_first_dragon` completes for every player
   within 128 blocks.
6. Kill Ignis, Maledictus, Scylla and the Ender Guardian; confirm each matching
   `bosses_ritual` task completes and craft the four Dragon Crystals from the
   trophies.
7. Place the four Dragon Crystals on the four bedrock pedestals inside the
   Better End Island tower; confirm the portal closes, a real Ender Dragon appears
   and `bosses_final_dragon` completes for everyone nearby after the kill.
8. Claim the reward, confirm `bosses_final_dragon_repeat` also completed, claim its
   4 skill tokens and 1 dragon token, then kill the dragon again and confirm the
   quest resets and the next dragon is one tier stronger.



