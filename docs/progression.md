# Progression and skills

Classes are data, not code. The pack ships thirteen Pufferfish Skills categories
under `config/puffish_skills/categories/<id>/`: one base tree, four class trees and
eight subclass trees. Every category is visible from the first launch; the previous
tree is the gate for the next one.

## Tree layout

```text
config/puffish_skills/config.json              # format version and category order
config/puffish_skills/categories/base/          # Adventurer: stats and class gates
config/puffish_skills/categories/melee/         # class: shared core, then a subclass
config/puffish_skills/categories/ranger/
config/puffish_skills/categories/summoner/
config/puffish_skills/categories/arcanist/
config/puffish_skills/categories/melee_skirmisher/     # subclass: the actual build
config/puffish_skills/categories/melee_juggernaut/
config/puffish_skills/categories/ranger_gunner/
config/puffish_skills/categories/ranger_marksman/
config/puffish_skills/categories/summoner_fighter/
config/puffish_skills/categories/summoner_artillery/
config/puffish_skills/categories/arcanist_spellslinger/
config/puffish_skills/categories/arcanist_archmage/
```

`config.json` pins the order of the tabs:

```json
{
  "version": 3,
  "categories": [
    "base", "melee", "ranger", "summoner", "arcanist",
    "melee_skirmisher", "melee_juggernaut",
    "ranger_gunner", "ranger_marksman",
    "summoner_fighter", "summoner_artillery",
    "arcanist_spellslinger", "arcanist_archmage"
  ]
}
```

Adding a category means creating the folder, listing its id in `config.json`, and
using a folder name that matches `[a-z0-9_]`. The folder name is also the id the
player's progress is stored against, so it is permanent.

## Visibility and gating

Every category sets `unlocked_by_default: true`, so all thirteen tabs are visible
from the first launch. Pufferfish only sends unlocked categories to the client, so a
hidden tree cannot be previewed; the pack gates progress with points instead.

- `base` starts with 1 point. Quest and advancement rewards add more points to
  `base`.
- A class gate in `base` pays 7 points into its class category through a sourced
  `puffish_skills:command` reward. The class tree has no starting points, so it
  cannot be spent until the gate is bought.
- A subclass gate in the class tree pays 14 points into the subclass category the
  same way. Fourteen is the longest legal build in a subclass tree.
- The `lock_command` removes the same source when the gate is locked or reset, so
  a budget never stacks.

The first class gates are mutually exclusive. `base_second` connects from any first
class and costs 15 points; `base_third` connects from any second class and costs 30.
There are four class columns at every tier, so the second and third tiers each offer
four choices. Same-class gates at different tiers are exclusive, so a class cannot be
taken twice. The base tree sets the Heracles dummy `sighmonk_pick_class`, which is
what `awakening_class` and `tutorial_skills` watch. `root_summoner` still sets
`sighmonk_pick_summoner` for older saves.

## category.json

| Field | Meaning in this pack |
| --- | --- |
| `title`, `description` | text on the category tab and the tree header |
| `icon` | `{"type": "item", "data": {"item": "..."}}` |
| `background` | `sighmonk:textures/gui/skills/<id>.png` from `sighmonk-skill-backgrounds` |
| `unlocked_by_default` | `true` for every category; gating is done with points |
| `exclusive_root` | `true` for class and subclass trees; `base` has one root |
| `starting_points` | `base` 1, class 0, subclass 0 |
| `spent_points_limit` | `base` 68, class 9, subclass 14 |

The base limit is exactly the maximum exclusive spend: 20 stat nodes, one first
class (1), the second discipline (15), one second class (1), the third discipline
(30) and one third class (1). A class tree costs 9 (two core nodes, seven stat
nodes, two free subclass gates); its 7-point budget forces a choice. A subclass
tree is a 1-point root, a three-node shared trunk, an exclusive fork into two
four-node branches and a 3-point shared capstone. The longest legal build costs 14,
so each subclass sets `spent_points_limit: 14`; the 21 points of node cost in the
file are never all spendable.

## definitions.json

A map from skill id to a template. `cost` is paid once when the node is bought;
`rewards` are applied while the node is unlocked.

```json
"melee_core_1": {
  "title": "+2 Armor",
  "icon": { "type": "item", "data": { "item": "cataclysm:gauntlet_of_guard" } },
  "cost": 1,
  "rewards": [
    {
      "type": "puffish_skills:attribute",
      "data": {
        "attribute": "minecraft:generic.armor",
        "value": 2,
        "operation": "addition"
      }
    }
  ]
}
```

- Roots use `cost: 0` in `base` and the class trees. A subclass root costs 1.
- Rewards are `puffish_skills:attribute` with 1.21.1 attribute ids:
  `minecraft:generic.<attribute>` for vanilla, and the mod id for modded ones.
  Iron's Spells exposes `irons_spellbooks:max_mana`, `mana_regen`, `spell_power`,
  `cast_time_reduction`, `cooldown_reduction`, `summon_damage`, `spell_resist`,
  `casting_movespeed` and one `*_spell_power` per school; Apothic Attributes exposes
  `apothic_attributes:crit_chance`, `crit_damage`, `dodge_chance`, `life_steal`,
  `armor_pierce`, `arrow_damage`, `arrow_velocity`, `draw_speed` and
  `projectile_damage`; Iron's Arms 'n Artifice exposes `irons_artifice:damage`,
  `fire_rate`, `reload_speed_multiplier`, `spread`, `ammo_consume_chance`,
  `piercing`, `ricochet`, `seeking`, `bullet_speed` and friends.
- `operation` is `addition`, `multiply_base` or `multiply_total`. The Ranger gun
  nodes use `multiply_base` because the gun attributes have a base of `0`; a flat
  `+0.05` would not be meaningful there. Vanilla movement speed is a percentage of
  the `0.1` base, so `value: 0.005` is +5%.
- A node that unlocks a tree pays the next pool with a sourced command:
  `unlock_command` = `puffish_skills points set @s <category> 7 sighmonk:<node>` and
  `lock_command` = `puffish_skills points set @s <category> 0 sighmonk:<node>`.
  `set` rather than `add` is deliberate: the command reward is re-evaluated on every
  login and config reload, so the gate source must stay at 7 instead of stacking.
  The source is the node id, so a reset removes exactly that budget and a re-pick
  grants it again. Class gates cost 1, `base_second` costs 15, a second class costs
  1, `base_third` costs 30 and a third class costs 1. Subclass gates cost 0.

## skills.json and connections.json

`skills.json` places every node and points at its definition. The `definition` value
must exist in `definitions.json`; a dangling reference is one of the ways a tree
fails to load. The root is marked with `"root": true`.

```json
"melee_core_1": { "x": 0, "y": 96, "definition": "melee_core_1" }
```

Coordinates are pixels in the tree canvas: `y` steps by 96 per tier. The base tree
is a six-tier stat grid above the class gates. The class gates use four columns at
`x = -144`, `-48`, `48` and `144` on the three class tiers (`y = 672`, `864` and
`1056`), with `base_second` at `y = 768` and `base_third` at `y = 960` between them.
A class tree is a three-wide grid with the subclass gates at `y = 384`. A subclass
tree keeps its trunk at `x = 0`, forks to `x = -96` and `96` at `y = 384`, and
converges on a capstone at `x = 0, y = 768`.

`connections.json` uses the v3 object form. `normal` edges make a node available;
`exclusive` edges make two nodes mutually exclusive, and every pair in the group
must be listed:

```json
{
  "normal": { "bidirectional": [["root_melee", "melee_core_1"]] },
  "exclusive": { "bidirectional": [["melee_skirmisher", "melee_juggernaut"]] }
}
```

The first-tier class nodes are mutually exclusive, and so is every other pair in a
class tier. `base_second` and `base_third` are not exclusive with the tiers above
them; they are exclusive only with the same class at another tier and with the
other classes in their own tier. That is what makes a second and third class cost
more without locking the player out. Each subclass tree lists its two fork entries
(`_4` and `_5`) and its two branch commit nodes (`_10` and `_11`) as exclusive. The second pair matters because the shared
`_12` capstone connects both branch ends: with only the entry pair, a player could
buy one branch, buy `_12`, and walk back into the other branch through the
bidirectional edge. A node that is not connected to the root is unreachable and can
never be bought, even if it is valid JSON.

## Point source

Points come from three places:

1. **Adventurer starting point.** `base` starts with 1 point.
2. **Class and subclass gates.** A class gate in `base` sets a 7-point source in
   its class pool; a subclass gate in the class tree sets a 14-point source in its
   subclass pool. Neither pool has starting points, so the tree is inert until its
   gate is bought.
3. **Heracles quest and advancement rewards.** Every reward calls the macro
   function `sighmonk:skillpoints`:

```json
{
  "type": "heracles:command",
  "command": "function sighmonk:skillpoints {amount:2,source:\"heracles:awakening_class\"}"
}
```

`skillpoints.mcfunction` writes to the Adventurer pool with
`puffish_skills points set @s base <amount> <source>`. The source is the quest id,
so a reward cannot pay twice. The advancement quests use the same macro with
sources such as `heracles:adv_01`.

The `base` limit is 68, which is exactly the maximum exclusive spend: 20 stat
nodes, one first class (1), the second discipline (15), one second class (1), the
third discipline (30) and one third class (1). Extra points stay in the pool; the
high second and third prices are what make finishing one class before branching
worthwhile.

There is no XP-to-point conversion. `experience.json` is absent from every category,
so killing mobs or mining blocks does not feed a tree.

### Debug commands

```mcfunction
# points in the Adventurer pool
/puffish_skills points add @s base 5
/puffish_skills points set @s base 20

# reset one tree (refunds the points spent in that pool)
/puffish_skills skills reset @s melee

# exercise the quest routing macro
/function sighmonk:skillpoints {amount:5,source:"debug:test"}
```

The respec item resets from the bottom up: subclasses first, then classes, then
`base`. Resetting a parent first would remove a budget source before the child pool
has refunded its spent points.

Older saves were created while class trees had 3 starting points and category
unlocks. `kubejs/server_scripts/sighmonk_migration.js` performs a one-time full
reset on first login, then clears the legacy `puffish_skills:starting` source from
the class and subclass pools. The player re-picks a class and gets the new 7-point
budget. Points that an old save already has in a subclass pool from the previous
quest routing are left alone.

## The thirteen trees

Every class carries an Iron's Spells spellbook in the curios slot. The trees do not
grant spells, they scale the attributes each playstyle leans on. Every class tree
has at least one spell-scaling node, so no class is "spells optional".

```text
Adventurer (base, 1 starting point, limit 68)
root: Adventurer
|-- 20 stat nodes: vitality, armor, agility, power, haste, mana, toughness,
|   endurance, luck, sprint, focus, force, quickness, reserve, stability,
|   recovery, warding, lethality, tenacity, fortune
`-- class gates, four columns per tier
    |-- base_melee / base_ranger / base_summoner / base_arcanist   cost 1
    `-- base_second                                cost 15, +2 Max Health
        |-- *_second                               cost 1, one of four
        `-- base_third                             cost 30, +1 Armor
            `-- *_third                            cost 1, one of the remaining three
```

The class gates also give a small stat: Melee +1 Armor, Ranger +25 Max Mana,
Summoner +5% Summon Damage, Arcanist +25 Max Mana. `base_second` and `base_third`
give +2 Max Health and +1 Armor. A second class therefore costs 16 points and a
third costs 31. Subclass gates give a small themed stat too: Skirmisher +2%
Movement Speed, Juggernaut +1 Armor, Gunner +5% Gun Damage, Marksman +5% Arrow
Damage, Fighter +1 Attack Damage, Artillery +25 Max Mana, Spellslinger +5%
Cooldown Reduction, Archmage +10% Spell Power.

```text
Melee (budget 7, limit 9)
root_melee
|-- melee_core_1 (+2 Armor) -> melee_core_2 (+10% Spell Power)
|   -> melee_skirmisher / melee_juggernaut
|-- melee_guard, melee_power, melee_momentum, melee_precision,
|   melee_toughness, melee_endurance, melee_stability
`-- 3-wide grid with cross-links; both subclass gates cost 0

Ranger (budget 7, limit 9)
root_ranger
|-- ranger_core_1 (+5% Gun Damage) -> ranger_core_2 (+10% Spell Power)
|   -> ranger_gunner / ranger_marksman
|-- ranger_aim, ranger_mana, ranger_haste, ranger_focus,
|   ranger_agility, ranger_reserve, ranger_reload
`-- 3-wide grid with cross-links; both subclass gates cost 0

Summoner (budget 7, limit 9)
root_summoner
|-- summoner_core_1 -> summoner_core_2 -> summoner_fighter / summoner_artillery
|-- summoner_bond, summoner_mana, summoner_vigor, summoner_focus,
|   summoner_agility, summoner_ward, summoner_regen
`-- 3-wide grid with cross-links; both subclass gates cost 0

Arcanist (budget 7, limit 9)
root_arcanist
|-- arcanist_core_1 (+25 Max Mana) -> arcanist_core_2 (+10% Spell Power)
|   -> arcanist_spellslinger / arcanist_archmage
|-- arcanist_cooldown, arcanist_cast_speed, arcanist_regen, arcanist_mobility,
|   arcanist_reserve, arcanist_resist, arcanist_focus
`-- 3-wide grid with cross-links; both subclass gates cost 0
```

### Subclass tree shape

Every subclass tree has the same shape: a root, three shared trunk nodes, a
mutually exclusive fork, and a convergence node after the two branch commits.

```text
<subclass>_root (1)
`-- <subclass>_1 (1)
    `-- <subclass>_2 (1)
        `-- <subclass>_3 (1)
            |-- <subclass>_4 (1)              branch A entry
            |   `-- <subclass>_6 (1)
            |       `-- <subclass>_8 (2)
            |           `-- <subclass>_10 (3)  branch A commit
            `-- <subclass>_5 (1)              branch B entry
                `-- <subclass>_7 (1)
                    `-- <subclass>_9 (2)
                        `-- <subclass>_11 (3)  branch B commit

<subclass>_10 and <subclass>_11 both connect to <subclass>_12 (3), the shared capstone.
```

`_4`/`_5` and `_10`/`_11` are exclusive. A player picks one entry and cannot buy
into the other branch, even through the shared capstone. `_12` is reachable from
either commit node, so it pays off the branch without forcing a specific one. The
longest legal build is `1 + 1 + 1 + 1 + 1 + 1 + 2 + 3 + 3 = 14`.

| Subclass | Branch A | Branch B | Shared capstone |
| --- | --- | --- | --- |
| Skirmisher | Precision: `+10%` crit chance, `+15%` crit damage, `+10%` dodge chance, Perfect Timing | Flurry: `+10%` attack speed, `+1` attack damage, `+15%` attack speed, Blade Dance | Skirmisher's Cadence |
| Juggernaut | Arms: `+2` attack damage, `+10%` attack speed, `+2` attack damage, Executioner | Bulwark: `+2` armor, `+1` armor toughness, `+10%` knockback resistance, Unbreakable | Juggernaut's Resolve |
| Gunner | Ballistics: `+10%` gun damage, `+1` piercing, `+15%` gun damage, Deadeye | Handling: `+5%` fire rate, `-10%` spread, `-15%` ammo use, Gunslinger | Gunner's Discipline |
| Marksman | Marksmanship: `+15%` arrow damage, `+10%` projectile damage, `+10%` draw speed, Deadeye | Precision: `+10%` crit chance, `+15%` crit damage, `+15%` projectile damage, True Shot | Marksman's Focus |
| Fighter | Arms: `+10%` attack speed, `+1` attack damage, `+15%` attack speed, Warmonger | Vanguard: `+2` armor, `+1` armor toughness, `+10%` knockback resistance, Unbreakable Bond | Fighter's Oath |
| Artillery | Spellcasting: `5%` faster casts, `+10%` spell power, `+50` max mana, Arcane Mastery | Summoner: `+10%` summon damage, `+50` max mana, `+15%` summon damage, Legion | Artillery's Barrage |
| Spellslinger | Tempo: `-10%` cooldown, `-10%` cast time, `-15%` cooldown, Overclock | Wellspring: `+25` max mana, `+10%` casting movement, `+50` max mana, Endless Well | Arcane Barrage |
| Archmage | Pyromancy: `+15%` fire power, `+10%` spell power, `+20%` fire power, Pyre | Storm: `+15%` lightning power, `+10%` spell power, `+20%` lightning power, Tempest | Archmage's Wrath |

Rewards are cumulative: a branch with several damage nodes gives its final value on
top of the trunk and the previous tiers. The branch commit nodes and the shared
capstone cost 3 because they carry the strongest rewards in the tree.

### Cross-class shared paths

Two themes deliberately repeat across categories, because the class fantasy
overlaps even though the categories are independent:

- **Frontline.** `melee_juggernaut_5`, `_7`, `_9`, `_11` and
  `summoner_fighter_5`, `_7`, `_9`, `_11` both walk through `+2` armor, `+1` armor
  toughness, `+10%` knockback resistance and an Unbreakable commit with `+4` max
  health and `+2` armor.
- **Spell economy.** `arcanist_spellslinger_1`, `_2`, `_3`, `_8`, `_10` and
  `summoner_artillery_4`, `_6`, `_8`, `_10` both invest in cast time, mana and
  spell power; the Spellslinger adds cooldown reduction, mana regeneration and
  casting movement.

The ids stay in their own categories; "shared" means the same design and rewards, not
a node that two categories read at once. Pufferfish stores progress per category, so
each purchase is independent.

The old Summoner ids (`minion_damage_*`, `minion_health_*`, `caster_speed_*` and the
short-lived `roll_*` branch) stay retired. Pufferfish keeps the stored ids for
players who had them, but the nodes no longer exist, so those points are gone.
Players who bought `_5`–`_8` before the branch layout keep those nodes unlocked;
only the rewards behind those ids changed, no id was renamed or removed.

The `ranger_spellshot_*` ids are retired in favour of `ranger_marksman_*`. That is
the one deliberate rename in the pack: progress stored against `ranger_spellshot`
does not carry over, and the old nodes are gone.

## Respec item

`sighmonk:skill_reset` (Echo of Rebirth) is registered in
`kubejs/startup_scripts/sighmonk_items.js`. The recipe in
`kubejs/server_scripts/sighmonk_recipes.js` is four echo shards, four netherite
ingots and a nether star.

Sneak + right-click resets the eight subclass trees, then the four class trees, then
`base`, and consumes the item. The order is required: `skills reset` refunds the
points spent in a pool before the parent gate's `lock_command` removes the budget
source. Re-picking a class restores its 7-point budget, and re-picking a subclass
gate restores its 14-point budget. The handler is
`kubejs/server_scripts/sighmonk_respec.js`; the tooltip is in
`kubejs/client_scripts/sighmonk_tooltips.js`. The one-time migration in
`sighmonk_migration.js` uses the same order.

## Advancement quests

`kubejs/server_scripts/sighmonk_advancements.js` counts displayed advancements in
`sighmonk_advancements`. Recipe advancements are ignored. On first join it seeds the
counter from the advancements the player already has; on every later advancement it
increments and fires `heracles dummy sighmonk_adv_<n>` for every threshold reached.
The same check runs on a 200-tick timer so a quest still completes after its reward
is claimed even if the player earns no new advancement in that moment. A full recount
every 1200 ticks raises the stored counter if the advancement event was ever missed.

The `Advancements` chapter has 20 quests with thresholds 5, 15, 30 ... 855. Each
quest pays one Adventurer point through `sighmonk:skillpoints`. After removing
Simply Swords the pack has 1006 advancement files without recipes, 879 of them
displayed, so the last step leaves a small buffer.

## Boss progression

The class trees are only one half of progression. The sixteen-boss Eye Hunt and the
12-eye End gate are documented in [bosses.md](bosses.md); that route is what turns
the class build into a journey through every boss mod in the pack.

## Summons

Iron's Spells owns summon behaviour, and the pack pins the two settings a Summoner
relies on:

- `config/irons_spellbooks-client.toml`: `[Summons] ownedSummonsGlow = true` - your
  summons are outlined so you can tell them apart in a fight.
- `config/irons_spellbooks-server.toml`: `[Misc] canAttackOwnSummons = false` - a
  player cannot damage their own summons.

Player control comes from `sighmonk_summons` 0.2.1 with its `sighmonk_core` 0.1.0
library: `/summons follow|stay|attack|goto|guard|passive|recall` orders and a radial
order wheel on `V`. The mod registers a `COMMON` config and generates
`config/sighmonk_summons-common.toml` on first launch; the pack does not ship that
file, so the instance keeps the mod defaults. `summon_guard` is not shipped: it
rewrites every summon target each tick and conflicts with per-summon orders, which
is why the Sighmonk mod marks it `discouraged`.

## Icon sources

Node icons use items the pack already ships so a node reads at a glance: Iron's
Spellbooks runes, upgrade orbs and rings for magic, Cataclysm gauntlets and cores
for melee, Mowzie's staves for the melee root, Iron's Artifice guns, bullets and
modifiers for the ranger. Both the category icon and the root node use the same
item. Any change must keep the id valid: a missing item shows as a broken texture
rather than failing loudly.

Backgrounds live in `config/paxi/resourcepacks/sighmonk-skill-backgrounds/` as
16x16 tiles. Every category points at its own file through
`sighmonk:textures/gui/skills/<id>.png`; Paxi force-loads the pack, so no manual
resource-pack selection is involved.

## Changing a tree safely

1. **Never rename or reuse an id.** Progress is stored per skill id; renaming a
   node silently drops that player's purchase. Retire the old id (remove it from
   `skills.json` and the connections) and add a new one instead. The only rename in
   the pack is `ranger_spellshot` → `ranger_marksman`, introduced with the
   four-class rework; treat it as closed.
2. Add the node to `definitions.json` first, then to `skills.json`, then connect it.
   A gate node also needs a `puffish_skills:command` reward whose `unlock_command`
   adds the next pool's budget and whose `lock_command` removes the same source.
3. Re-check the budget: the longest legal build must fit `spent_points_limit`.
   Exclusive branches mean the sum of every node cost is not the spendable total.
   The base limit is the maximum exclusive spend, so adding a stat node means
   raising it in the same commit.
4. Run `.\scripts\validate.ps1` - it proves the JSON parses, not that the tree is
   reachable. Check every connection endpoint and walk the graph from the root
   before committing.
5. Launch the instance and open the skills screen. "Invalid configuration" on that
   screen sends the reason to `logs/latest.log`; search for `puffish_skills`.
   Check the respec item and one advancement quest in the same session.

Ids follow the scheme already in use: `<class>_<branch>_<tier>`, for example
`ranger_gunner_5` for a possible fifth tier.