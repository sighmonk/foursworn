# Progression and skills

Classes are data, not code. Each class is a Pufferfish Skills category under
`config/puffish_skills/categories/<id>/`, and the whole progression ships as
plain files that the player's client reads on launch.

## Tree layout

```text
config/puffish_skills/config.json           # format version and category list
config/puffish_skills/categories/summoner/  # class id, also the progress key
  category.json                             # title, icon, background, point budget
  definitions.json                          # one entry per node: title, cost, rewards
  skills.json                               # id -> position and definition reference
  connections.json                          # [from, to] edges
  experience.json                           # optional point source, absent today
config/puffish_skills/categories/melee/     # same four files
config/puffish_skills/categories/ranger/    # same four files
```

`config.json` pins the schema:

```json
{ "version": 3, "categories": ["summoner", "melee", "ranger"] }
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
| `unlocked_by_default` | `true`: all three classes are visible without an unlock step |
| `exclusive_root` | `true`: once a class root is bought, the other roots of that category are locked |
| `starting_points` | `0`: every point comes from a quest reward, so the first quest must be finished before a root can be bought |
| `spent_points_limit` | `13`: the cap, so points earned past it are wasted |

Every class tree is nine nodes costing nine points, so the cap leaves four points
of margin. Raising the node count or the cost requires raising
`spent_points_limit` in the same change, otherwise late nodes become unreachable.

`exclusive_root` only guards the roots **inside one category**. Pufferfish has no
switch that stops a player from opening a second class, and each category keeps its
own point pool. Treat the three tabs as three builds of the same character: the
intent is one class, the mod does not enforce it. A future class picker can use
`/puffish_skills category unlock <player> <category>` with
`unlocked_by_default: false` if hard locking is wanted.

## definitions.json

A map from skill id to a template. `cost` is paid once when the node is bought;
`rewards` are applied while the node is unlocked.

```json
"melee_juggernaut_4": {
  "title": "+2 Attack Damage",
  "icon": { "type": "item", "data": { "item": "minecraft:netherite_sword" } },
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

- `required_spent_points` is optional; the roots use `0`, everything else omits it.
- Rewards are `puffish_skills:attribute` with 1.21.1 attribute ids:
  `minecraft:generic.<attribute>` for vanilla, and the mod id for modded ones.
  Iron's Spells exposes `irons_spellbooks:max_mana`, `mana_regen`, `spell_power`,
  `cast_time_reduction`, `cooldown_reduction`, `summon_damage`, `casting_movespeed`
  and one `*_spell_power` per school; Iron's Arms 'n Artifice exposes
  `irons_artifice:damage`, `fire_rate`, `reload_speed_multiplier` and friends. All
  of them resolve from the attribute registry at load time.
- `operation` is `addition`, `multiply_base` or `multiply_total`. The Ranger gun
  nodes use `multiply_base` because the gun attributes have a base of `0` and Iron's
  Arms applies the modifier to the gun's own component value; a percentage is
  meaningful there, a flat `+0.05` would not be. Vanilla movement speed works the
  other way: the player base is `0.1`, so `value: 0.005` is +5% and `0.01` is +10%.
  That is why speed nodes are not `+5` but `+0.005`.
- Iron's Spells multipliers all start at `1.0`: `+0.1` to `spell_power` or
  `summon_damage` is +10%, `+50` to `max_mana` is half of the base 100, and
  `+0.05` to `cast_time_reduction` or `cooldown_reduction` is a 5% faster cast or
  cooldown.

## skills.json and connections.json

`skills.json` places every node and points at its definition. The `definition` value
must exist in `definitions.json`; a dangling reference is one of the ways a tree
fails to load. The root is marked with `"root": true`.

```json
"melee_skirmisher_1": { "x": -128, "y": 96, "definition": "melee_skirmisher_1" }
```

Coordinates are pixels in the tree canvas: `y` steps by 96 per tier, the root sits
at `(0, 0)` and the two branches of every class sit at `x = -128` and `x = 128`.
Keep that grid so the lines do not cross.

`connections.json` is a list of directed-looking pairs. The tree is traversed in
both directions, so the file only needs the parent as the first element:

```json
[["root_melee", "melee_skirmisher_1"], ["melee_skirmisher_1", "melee_skirmisher_2"]]
```

A node that is not connected to the root is unreachable and can never be bought,
even if it is valid JSON.

## Boss progression

The class trees are only one half of progression. The sixteen-boss Eye Hunt and
the 12-eye End gate are documented in [bosses.md](bosses.md); that route is what
turns the class build into a journey through every boss mod in the pack.

## The three classes

Every class carries an Iron's Spells spellbook in the curios slot. The trees do not
grant spells, they scale the attributes each playstyle leans on, so the class picks
the schools and tools it wants to use.

```text
Summoner
root_summoner (+1 point to enter)
|-- summoner_fighter_1    +1 Attack Damage
|   `-- summoner_fighter_2    +2 Max Health
|       `-- summoner_fighter_3    +10% Summon Damage
|           `-- summoner_fighter_4    +10% Attack Speed
`-- summoner_artillery_1    +10% Spell Power
    `-- summoner_artillery_2    +50 Max Mana
        `-- summoner_artillery_3    +50% Mana Regeneration
            `-- summoner_artillery_4    5% Faster Casts

Melee
root_melee (+1 point to enter)
|-- melee_skirmisher_1    +5% Movement Speed
|   `-- melee_skirmisher_2    +5% Movement Speed
|       `-- melee_skirmisher_3    +10% Attack Speed
|           `-- melee_skirmisher_4    +10% Casting Movement Speed
`-- melee_juggernaut_1    +2 Armor
    `-- melee_juggernaut_2    +2 Armor
        `-- melee_juggernaut_3    +2 Max Health
            `-- melee_juggernaut_4    +2 Attack Damage

Ranger
root_ranger (+1 point to enter)
|-- ranger_gunner_1    +5% Gun Damage
|   `-- ranger_gunner_2    +5% Fire Rate
|       `-- ranger_gunner_3    +10% Reload Speed
|           `-- ranger_gunner_4    +10% Gun Damage
`-- ranger_spellshot_1    +10% Spell Power
    `-- ranger_spellshot_2    5% Faster Casts
        `-- ranger_spellshot_3    5% Faster Cooldowns
            `-- ranger_spellshot_4    +10% Lightning Spell Power
```

The Summoner is the original class rebuilt around its two playstyles: a fighting
summoner who swings alongside the summon (attack damage, health, summon damage,
attack speed) and an artillery summoner who stays back (spell power, mana, mana
regeneration, cast time). The Melee class has a skirmisher branch for mobility and
a juggernaut branch for armour, health and damage. The Ranger mixes Iron's Arms 'n
Artifice guns with ranged spellcasting.

The old Summoner ids (`minion_damage_*`, `minion_health_*`, `caster_speed_*` and
the short-lived `roll_*` branch) are retired. Pufferfish keeps the stored ids for
players who had them, but the nodes no longer exist, so those points are gone.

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

## Point source

Points come from quests only, never from vanilla XP:

1. `starting_points: 0` in each `category.json`, so a fresh character owns nothing.
2. Heracles quest rewards. Every class chapter pays through
   `puffish_skills points set @s summoner <n> heracles:<quest-id>`, which is
   idempotent per source, so reclaiming a reward cannot pay twice. `awakening_survive`
   pays the first point, which is what buys the class root.

There is no XP-to-point conversion. `experience.json` is absent from every
category, so killing mobs or mining blocks does not feed the tree; a player who
wants more points finishes quests. Adding a gameplay source is a new
`experience.json` in the category folder (Pufferfish supports break block, mine
block, kill entity, craft, smelt, enchant, fish, take damage and heal sources), not
a new mod, but it changes the economy and needs its own balance pass.

Only the Summoner chapter pays points today. The melee and ranger trees stay empty
until their own chapters ship a reward that targets those categories.

## Icon sources

Node icons use items the pack already ships so a node reads at a glance: Iron's
Spellbooks runes, upgrade orbs and rings for magic, Cataclysm gauntlets and cores
for melee, Mowzie's staves for the melee root, Iron's Artifice guns, bullets and
modifiers for the ranger. Both the category icon and the root node use the same
item. Any change must keep the id valid: a missing item shows as a broken texture
rather than failing loudly.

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

Ids follow the scheme already in use: `<class>_<branch>_<tier>`, for example
`ranger_gunner_5` for a possible fifth tier.
