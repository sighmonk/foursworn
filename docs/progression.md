# Progression and skills

Classes are data, not code. Each class is a Pufferfish Skills category under
`config/puffish_skills/categories/<id>/`, and the whole progression ships as
plain files that the player's client reads on launch.

## Tree layout

```text
config/puffish_skills/config.json           # format version and category list
config/puffish_skills/categories/summoner/
  category.json                             # title, icon, background, point budget
  definitions.json                          # one entry per node: title, cost, rewards
  skills.json                               # id -> position and definition reference
  connections.json                          # [from, to] edges
  experience.json                           # optional point source, absent today
```

`config.json` pins the schema:

```json
{ "version": 3, "categories": ["summoner"] }
```

Adding a category means creating the folder, listing its id in `config.json`, and
using a folder name that matches `[a-z0-9_-]`. The folder name is also the id the
player's progress is stored against, so it is permanent.

## category.json

| Field | Meaning in this pack |
| --- | --- |
| `title`, `description` | text on the class selection screen |
| `icon` | `{"type": "item", "data": {"item": "..."}}` |
| `background` | texture path for the tree background, currently the vanilla stone advancement background |
| `unlocked_by_default` | `true`: a new player can pick Summoner without an unlock step |
| `exclusive_root` | `true`: the class root behaves as a single exclusive entry point |
| `starting_points` | `1`: what a fresh player has to spend |
| `spent_points_limit` | `24`: the cap, so points earned past it are wasted |

The budget and the tree size are coupled: the Summoner tree has 18 nodes costing 20
points in total (two extra-roll nodes cost 2), so the cap leaves a small margin.
Raising the node count or the cost requires raising `spent_points_limit` in the
same change, otherwise late nodes become unreachable.

## definitions.json

A map from skill id to a template. `cost` is paid once when the node is bought;
`rewards` are applied while the node is unlocked.

```json
"minion_damage_3": {
  "title": "+2 Attack Damage",
  "icon": { "type": "item", "data": { "item": "minecraft:diamond_sword" } },
  "cost": 1,
  "rewards": [
    {
      "type": "puffish_skills:attribute",
      "data": {
        "attribute": "minecraft:generic.attack_damage",
        "value": 2,
        "operation": "addition"
      }
    }
  ]
}
```

- `required_spent_points` is optional; the root uses `0`, everything else omits it.
- Rewards are `puffish_skills:attribute` with 1.21.1 attribute ids of the form
  `minecraft:generic.<attribute>`. The `1.21.2+` `minecraft:attack_damage` style
  ids do not exist on this version. Modded attributes work the same way: the roll
  branch uses `combat_roll:distance`, `combat_roll:recharge` and
  `combat_roll:count` from the Combat Roll mod, resolved from the attribute
  registry at load time.
- `operation` is `addition` here. Movement speed is a fraction of the attribute
  base: the player base is `0.1`, so `value: 0.005` is +5% and `0.01` is +10%.
  That is why speed nodes are not `+5` but `+0.005`.

## skills.json and connections.json

`skills.json` places every node and points at its definition. The `definition` value
must exist in `definitions.json`; a dangling reference is one of the ways a tree
fails to load. The root is marked with `"root": true`.

```json
"minion_damage_1": { "x": -128, "y": 96, "definition": "minion_damage_1" }
```

Coordinates are pixels in the tree canvas: `y` steps by 96 per tier, and the
Summoner branches sit at `x = -128`, `0`, `128`, `256`, `384` and `512`. Keep that
grid so the lines do not cross.

`connections.json` is a list of directed-looking pairs. The tree is traversed in
both directions, so the file only needs the parent as the first element:

```json
[["root_summoner", "minion_damage_1"], ["minion_damage_1", "minion_damage_2"]]
```

A node that is not connected to the root is unreachable and can never be bought,
even if it is valid JSON.

## The current Summoner tree

```text
root_summoner (+1 point to enter)
|-- minion_damage_1  (+1 Attack Damage)
|   `-- minion_damage_2  (+1 Attack Damage)
|       `-- minion_damage_3  (+2 Attack Damage)
|-- minion_health_1  (+2 Max Health)
|   `-- minion_health_2  (+2 Max Health)
|       `-- minion_health_3  (+4 Max Health)
|-- caster_speed_1  (+5% Movement Speed)
|   `-- caster_speed_2  (+5% Movement Speed)
|       `-- caster_speed_3  (+10% Movement Speed)
|-- roll_distance_1  (+0.5 Roll Distance)
|   `-- roll_distance_2  (+0.5 Roll Distance)
|       `-- roll_distance_3  (+1 Roll Distance)
|-- roll_recharge_1  (+10% Roll Recharge)
|   `-- roll_recharge_2  (+10% Roll Recharge)
|       `-- roll_recharge_3  (+20% Roll Recharge)
`-- roll_count_1  (+1 Extra Roll, 2 points)
    `-- roll_count_2  (+1 Extra Roll, 2 points)
```

The branches are named `minion_*` but the rewards apply to the player attributes.
Summon damage scaling comes from the spell and familiar mods, not from this tree.

The `roll_*` branch upgrades Combat Roll. Its attributes work in mod units:
`combat_roll:distance` is in blocks over a base of 3, `combat_roll:recharge` is a
rate where the base 20 is 1x (so `+2` is +10% cooldown recovery, the same as one
level of the Acrobat enchantment), and `combat_roll:count` is a whole extra roll.
The full branch takes the roll from 3 to 5 blocks, from 1x to 1.4x recharge and
from 1 to 3 rolls.

## Point source

`experience.json` is not present, so the tree defines no XP source of its own. A
player starts with `starting_points` and currently has no in-pack way to earn more;
any extra points would have to come from an integration such as Iron's Spells
Dynamic Skill Trees or Pufferfish's Unofficial Additions. Adding a point source is
a new `experience.json` in the category folder, not a new mod.

## Changing a tree safely

1. **Never rename or reuse an id.** Progress is stored per skill id; renaming a
   node silently drops that player's purchase. Retire the old id (remove it from
   `skills.json` and the connections) and add a new one instead.
2. Add the node to `definitions.json` first, then to `skills.json`, then connect it.
3. Re-check the budget: the tree's total cost must fit `spent_points_limit`.
4. Run `.\scripts\validate.ps1` - it proves the JSON parses, not that the tree is
   reachable.
5. Launch the instance and open the skills screen. "Invalid configuration" on
   that screen sends the reason to `logs/latest.log`; search for `puffish_skills`.

Ids follow the branch scheme already in use: `<branch>_<tier>`, for example
`minion_health_4` for a possible fourth tier.
