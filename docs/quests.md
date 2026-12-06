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
- Rewards stay modest: skill points, experience, one or two themed items. No reward
  may skip a boss or hand out end-game gear.

## Shape

Six chapters, unlocked in order, one optional side chapter. Every chapter has a
handful of story beats plus a "mastery" objective that sends the player back into
the world instead of the UI.

| Chapter | Level band | Theme | Gate to next chapter |
| --- | --- | --- | --- |
| 1. Awakening | 0-10 | survive, settle, pick a class | Summoner category unlocked |
| 2. Hearth and Trade | 10-20 | villages, Waystones, first villagers, first trades | a Waystone network of three stones |
| 3. Beneath the Stone | 20-35 | Alex's Caves, Apotheosis enchanting, first dungeon boss | one Cataclysm or BOMD boss defeated |
| 4. The Burning Gate | 35-50 | Nether, Incendium, Apothic spawners, blade of the Nether | Nether boss defeated |
| 5. The Long Night | 50-65 | End Remastered eyes, dragon, elytra, shulkers | dragon defeated |
| 6. Mastery | 65+ | Create industry, Cataclysm finale, Gateways, relic hunt | none, endless |
| Side. Collector | any | Relics, Artifacts, Apotheosis affixes | none |

## Chapter contents

Each entry is one quest: `id` is stable forever, the objective is what the player
does, the reward is what they get.

### 1. Awakening

| id | Objective | Reward |
| --- | --- | --- |
| `awakening/survive` | survive the first night (sleep in a bed) | 1 skill point |
| `awakening/gather` | 64 cobblestone, 32 logs, 16 coal | 1 skill point, 8 bread |
| `awakening/claim` | place a bed, a chest and a crafting table in one spot | Summoner focus, 16 torches |
| `awakening/class` | open the skills screen and unlock the Summoner category | 2 skill points |
| `awakening/first_summon` | summon your first familiar | 1 skill point, 5 levels |
| `awakening/spell` | cast a spell from Iron's Spellbooks | 1 skill point, spell scroll |

### 2. Hearth and Trade

| id | Objective | Reward |
| --- | --- | --- |
| `hearth/village` | enter a village and talk to three named villagers | 1 skill point |
| `hearth/trade` | complete ten trades | 1 skill point, 8 emeralds |
| `hearth/waystone` | activate a Waystone | Waystone recipe hint, 1 point |
| `hearth/network` | activate three Waystones and link them | Waystone Teleport Pets scroll, 2 points |
| `hearth/guard` | defend a village during a raid | Guard Villagers banner, 1 point |
| `hearth/cure` | cure a zombie villager | 1 point, golden apple |

### 3. Beneath the Stone

| id | Objective | Reward |
| --- | --- | --- |
| `stone/cave` | visit three Alex's Caves biomes | 2 points, night vision potion |
| `stone/enchant` | reach Apotheosis enchanting level 30 on one item | 1 point, Apothic Enchanting tome |
| `stone/loot` | open twenty Lootr chests | 1 point, Loot Journal |
| `stone/first_boss` | defeat a BOMD or Mowzie's boss | 2 points, boss trophy |
| `stone/spawner` | convert a spawner with Apothic Spawners | 1 point, spawner upgrade |

### 4. The Burning Gate

| id | Objective | Reward |
| --- | --- | --- |
| `nether/portal` | build and enter a Nether portal | 1 point |
| `nether/fortress` | reach a Nether fortress | 1 point, fire resistance potion |
| `nether/blaze` | collect twelve blaze rods | 1 point, blaze burner |
| `nether/incendium` | find an Incendium structure | 2 points, Incendium map |
| `nether/boss` | defeat the Nether boss of Cataclysm | 3 points, Cataclysm weapon |

### 5. The Long Night

| id | Objective | Reward |
| --- | --- | --- |
| `end/eyes` | collect all End Remastered eyes | 3 points, End Remastered journal |
| `end/stronghold` | locate a stronghold | 1 point, 16 ender pearls |
| `end/dragon` | defeat the remastered Ender Dragon | 5 points, dragon head |
| `end/elytra` | obtain an elytra | 1 point, firework stack |
| `end/shulker` | bring back a shulker box | 1 point, shulker shell |

### 6. Mastery

| id | Objective | Reward |
| --- | --- | --- |
| `mastery/create` | build a working Create contraption | 2 points, andesite alloy stack |
| `mastery/factory` | produce 1000 of one Create item per hour | 3 points, factory blueprint |
| `mastery/gateway` | clear a Gateways to Eternity wave | 2 points |
| `mastery/cataclysm` | defeat the Cataclysm finale | 5 points, Cataclysm relic |
| `mastery/summoner` | unlock every Summoner skill | 5 points, Summoner cape |

### Side. Collector

| id | Objective | Reward |
| --- | --- | --- |
| `collector/relic` | find five Relics | 1 point each five |
| `collector/artifact` | collect ten Artifacts | 1 point |
| `collector/apotheosis` | roll a mythic affix | 2 points |

## Reward rules

- Skill points are the default currency, delivered through Pufferfish Skills so the
  tree stays the single progression system.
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
- The issue *Choose the quest engine* (#41) is therefore closed by decision: content
  work goes into chapters, not into an engine comparison.
- Chapters map one-to-one to files so a chapter can be reviewed and merged alone.
- Each chapter needs a smoke test: a fresh world, `/give` the prerequisites, walk
  the chapter, confirm no quest is stuck on an item the pack cannot produce.
- Rewards may not depend on `side`: a server must be able to grant everything a
  client-only mod would have shown.
