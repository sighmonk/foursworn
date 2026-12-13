# Boss models: the licence search

The five custom bosses still render as borrowed mobs. This page records what a
free, licence-safe replacement search actually found, so the work does not start
again from zero. It is a research result, not a promise that a model ships.

| Boss | Placeholder today | Wanted |
| --- | --- | --- |
| Echo of Tyros, the Crimson Flame | `irons_spellbooks:fire_boss` | fire and ash |
| Lord Pumpkinhead, the Verdant Rot | `born_in_chaos_v1:lord_pumpkinhead` | rot and overgrowth |
| Void Blossom, the Azure Bloom | `bosses_of_mass_destruction:void_blossom` | void and azure |
| Ender Guardian, the Violet Warden | `cataclysm:ender_guardian` | warden construct |
| Ender Dragon Reborn | `minecraft:ender_dragon` | own silhouette |

## Two ways a model can reach the game

- **GeckoLib entity in `sighmonk-mods`.** Full control of geometry, texture and
  animation, and GeckoLib is already in the pack. Costs a mod release, a new entity
  id per boss, and a network/render path.
- **Client resource pack plus Entity Model Features (EMF), already shipped.** CEM
  replaces the model of an entity the vanilla renderer draws, so it fits the reborn
  dragon (`minecraft:ender_dragon`). It cannot touch the GeckoLib mobs behind the
  four apocalypse disguises.

Fiw Bosses cannot load geometry at all: its bosses are a `renderEntity` disguise or
a skin override, so a bespoke model has to come through one of the two routes above.

## What the search found

Every row was opened and its licence read, not inferred from a search snippet.

| Boss | Candidate | Source | Licence | Format | Animations | Redistribute? |
| --- | --- | --- | --- | --- | --- | --- |
| Lord Pumpkinhead | `tree_monster` | `FrenchKrab/mc-blockbench-models` (`mobs/tree_monster.bbmodel`) | CC-BY-4.0 | Blockbench `.bbmodel` | idle, walk, attack | yes, with attribution |
| Echo of Tyros | `phoenix` | `sssssss22212/FantasyCreatures-Mod-1.16.5` | none (all rights reserved by default) | Bedrock `.geo.json` + `.animation.json` | idle, walk, attack | needs permission |
| Void Blossom | `shadow_wraith`, `abyssal_demon` | `sssssss22212/FantasyCreatures-Mod-1.16.5` | none | Bedrock `.geo.json` + `.animation.json` | idle, walk, attack | needs permission |
| Ender Guardian | `crystal_golem` | `sssssss22212/FantasyCreatures-Mod-1.16.5` | none | Bedrock `.geo.json` + `.animation.json` | idle, walk, attack | needs permission |
| Ender Dragon Reborn | `ancient_dragon`, `mini_dragon` | `sssssss22212/FantasyCreatures-Mod-1.16.5` | none | Bedrock `.geo.json` + `.animation.json` | idle, walk, fly, attack | needs permission |

GeckoLib itself is MIT, but its repository no longer ships example models.

No CC0, CC-BY or MIT CEM (`.jem`/`.jpm`) dragon or warden model was found in any
free source that states a licence.

## Conclusion per boss

- **Lord Pumpkinhead** is the only boss with a usable asset today: the CC-BY
  `tree_monster` from FrenchKrab, exported from `.bbmodel` to GeckoLib and
  retextured. It reads as overgrowth, not as a pumpkin, so it is a fallback rather
  than a final answer.
- **The other four have no licence-safe candidate.** The best theme matches are all
  in the unlicensed FantasyCreatures repository, which is "all rights reserved"
  until its author grants written permission for modification and redistribution in
  a free modpack.

## Recommendation

1. Do not import anything from an unlicensed repository.
2. Commission or author original Blockbench models for four bosses, with the
   modpack licence (CC BY-NC-SA 4.0) in mind; or ask `sssssss22212` for permission
   in writing and record it in `CREDITS.md`.
3. Take the `tree_monster` only if a pumpkin redesign is not happening, and credit
   FrenchKrab in `CREDITS.md` with the CC-BY-4.0 notice.
4. The reborn dragon stays on the EMF route when an original CEM model exists; it
   needs no new entity id and no mod release.

[#334](https://github.com/sighmonk/foursworn/issues/334) stays blocked until at
least one model has a recorded licence. [#333](https://github.com/sighmonk/foursworn/issues/333)
is this page.
