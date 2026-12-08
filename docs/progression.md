# Progression and skills

Classes are data, not code. The pack ships ten Pufferfish Skills categories under
`config/puffish_skills/categories/<id>/`: one base tree, three class trees and six
subclass trees. The whole progression is plain files that the player's client reads
on launch.

## Tree layout

```text
config/puffish_skills/config.json              # format version and category order
config/puffish_skills/categories/base/          # Adventurer: pick a class
config/puffish_skills/categories/melee/         # class: shared core, then a subclass
config/puffish_skills/categories/ranger/
config/puffish_skills/categories/summoner/
config/puffish_skills/categories/melee_skirmisher/     # subclass: the actual build
config/puffish_skills/categories/melee_juggernaut/
config/puffish_skills/categories/ranger_gunner/
config/puffish_skills/categories/ranger_spellshot/
config/puffish_skills/categories/summoner_fighter/
config/puffish_skills/categories/summoner_artillery/
```

`config.json` pins the order of the tabs:

```json
{
  "version": 3,
  "categories": [
    "base", "melee", "ranger", "summoner",
    "melee_skirmisher", "melee_juggernaut",
    "ranger_gunner", "ranger_spellshot",
    "summoner_fighter", "summoner_artillery"
  ]
}
```

Adding a category means creating the folder, listing its id in `config.json`, and
using a folder name that matches `[a-z0-9_]`. The folder name is also the id the
player's progress is stored against, so it is permanent.

## Visibility

`base` is the only category with `unlocked_by_default: true`. The class and
subclass categories set it to `false`; Pufferfish only sends unlocked categories to
the client, so the other nine tabs are invisible until a skill unlocks them:

- a class node in `base` runs `puffish_skills category unlock @s <class>`;
- a subclass node in the class tree unlocks the matching subclass category;
- `lock_command` reverses the same command when the node is removed.

The base tree also sets the Heracles dummy `sighmonk_pick_class`, which is what
`awakening_class` and `tutorial_skills` watch. `base_summoner` and `root_summoner`
still set `sighmonk_pick_summoner` for older saves.

## category.json

| Field | Meaning in this pack |
| --- | --- |
| `title`, `description` | text on the category tab and the tree header |
| `icon` | `{"type": "item", "data": {"item": "..."}}` |
| `background` | `sighmonk:textures/gui/skills/<id>.png` from `sighmonk-skill-backgrounds` |
| `unlocked_by_default` | `true` only for `base` |
| `exclusive_root` | `true` for every tree with one root; it prevents a second root in the same category |
| `starting_points` | `base` 1, class 3, subclass 0 |
| `spent_points_limit` | `base` 1, class 3, subclass 13 |

The class trees cost three points: two shared core nodes and one subclass choice.
The subclass trees cost five points today and keep a limit of 13 so the expansion in
[issue #126](https://github.com/sighmonk/sighmonk-modpack/issues/126) can add nodes
without a second budget change. Changing a tree's total cost requires changing
`spent_points_limit` in the same commit.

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
  `cast_time_reduction`, `cooldown_reduction`, `summon_damage`, `casting_movespeed`
  and one `*_spell_power` per school; Iron's Arms 'n Artifice exposes
  `irons_artifice:damage`, `fire_rate`, `reload_speed_multiplier` and friends.
- `operation` is `addition`, `multiply_base` or `multiply_total`. The Ranger gun
  nodes use `multiply_base` because the gun attributes have a base of `0`; a flat
  `+0.05` would not be meaningful there. Vanilla movement speed is a percentage of
  the `0.1` base, so `value: 0.005` is +5%.
- A node that unlocks a category uses `puffish_skills:command` with both
  `unlock_command` and `lock_command`, so a respec hides the tab again instead of
  leaving it open.

## skills.json and connections.json

`skills.json` places every node and points at its definition. The `definition` value
must exist in `definitions.json`; a dangling reference is one of the ways a tree
fails to load. The root is marked with `"root": true`.

```json
"melee_core_1": { "x": 0, "y": 96, "definition": "melee_core_1" }
```

Coordinates are pixels in the tree canvas: `y` steps by 96 per tier. The base tree
places the three class nodes at `x = -96, 0, 96`; the class trees put the subclass
choices at `x = -96` and `96`; the subclass trees are a single column at `x = 0`.

`connections.json` uses the v3 object form. `normal` edges make a node available;
`exclusive` edges make two nodes mutually exclusive, and every pair in the group
must be listed:

```json
{
  "normal": { "bidirectional": [["root_melee", "melee_core_1"]] },
  "exclusive": { "bidirectional": [["melee_skirmisher", "melee_juggernaut"]] }
}
```

The base tree lists all three class pairs as exclusive. A node that is not
connected to the root is unreachable and can never be bought, even if it is valid
JSON.

## Point source

Points come from two places:

1. **Category starting points.** `base` starts with 1 point to buy a class; each
   class tree starts with 3 points to buy the two core nodes and one subclass.
   Subclasses start at 0.
2. **Heracles quest rewards.** Every quest point reward calls the macro function
   `sighmonk:classpoints`:

```json
{
  "type": "heracles:command",
  "command": "function sighmonk:classpoints {amount:2,source:\"heracles:awakening_class\"}"
}
```

`classpoints.mcfunction` writes the points into all six subclass pools with
`puffish_skills points set @s <category> <amount> <source>`. The quest id is the
source, so a reward cannot pay twice; points in a locked pool stay invisible until
that subclass is unlocked. The cap is 13 per subclass, and the current trees spend
5, so later chapters and the expansion issue have room.

There is no XP-to-point conversion. `experience.json` is absent from every category,
so killing mobs or mining blocks does not feed a tree.

### Debug commands

```mcfunction
# unlock a tab without playing the tree
/puffish_skills category unlock @s melee
/puffish_skills category unlock @s melee_skirmisher

# grant or set points in one pool
/puffish_skills points add @s melee_skirmisher 5
/puffish_skills points set @s melee_skirmisher 13

# reset and erase
/puffish_skills skills reset @s melee_skirmisher
/puffish_skills category erase @s melee_skirmisher

# exercise the quest routing macro
/function sighmonk:classpoints {amount:5,source:"debug:test"}
```

Players who bought the old flat Summoner branches lose those node ids when the
branch moves into `summoner_fighter` and `summoner_artillery`. The old points stay
in the `summoner` pool, which is now capped at 3; grant the new pools with the debug
commands above if a save needs to be repaired.

## The ten trees

Every class carries an Iron's Spells spellbook in the curios slot. The trees do not
grant spells, they scale the attributes each playstyle leans on.

```text
Adventurer (base, 1 point)
root: Adventurer
|-- base_melee       unlock melee
|-- base_ranger      unlock ranger
`-- base_summoner    unlock summoner
    (the three are mutually exclusive)

Melee (3 points)
root_melee
`-- melee_core_1    +2 Armor
    `-- melee_core_2    +5% Movement Speed
        |-- melee_skirmisher    unlock Skirmisher
        `-- melee_juggernaut    unlock Juggernaut

Ranger (3 points)
root_ranger
`-- ranger_core_1    +5% Gun Damage
    `-- ranger_core_2    +10% Spell Power
        |-- ranger_gunner    unlock Gunner
        `-- ranger_spellshot    unlock Spellshot

Summoner (3 points)
root_summoner
`-- summoner_core_1    +2 Max Health
    `-- summoner_core_2    +10% Summon Damage
        |-- summoner_fighter    unlock Fighter
        `-- summoner_artillery    unlock Artillery
```

Each subclass tree is a root plus its four existing tier nodes:

```text
<subclass>_root
`-- <subclass>_1
    `-- <subclass>_2
        `-- <subclass>_3
            `-- <subclass>_4
```

| Subclass | Nodes |
| --- | --- |
| Fighter | +1 Attack Damage, +2 Max Health, +10% Summon Damage, +10% Attack Speed |
| Artillery | +10% Spell Power, +50 Max Mana, +50% Mana Regeneration, 5% Faster Casts |
| Skirmisher | +5% Movement Speed, +5% Movement Speed, +10% Attack Speed, +10% Casting Movement Speed |
| Juggernaut | +2 Armor, +2 Armor, +2 Max Health, +2 Attack Damage |
| Gunner | +5% Gun Damage, +5% Fire Rate, +10% Reload Speed, +10% Gun Damage |
| Spellshot | +10% Spell Power, 5% Faster Casts, 5% Faster Cooldowns, +10% Lightning Spell Power |

The old Summoner ids (`minion_damage_*`, `minion_health_*`, `caster_speed_*` and the
short-lived `roll_*` branch) stay retired. Pufferfish keeps the stored ids for
players who had them, but the nodes no longer exist, so those points are gone.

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
   `skills.json` and the connections) and add a new one instead.
2. Add the node to `definitions.json` first, then to `skills.json`, then connect it.
3. Re-check the budget: the tree's total cost must fit `spent_points_limit`.
4. Run `.\scripts\validate.ps1` - it proves the JSON parses, not that the tree is
   reachable.
5. Launch the instance and open the skills screen. "Invalid configuration" on that
   screen sends the reason to `logs/latest.log`; search for `puffish_skills`.

Ids follow the scheme already in use: `<class>_<branch>_<tier>`, for example
`ranger_gunner_5` for a possible fifth tier.