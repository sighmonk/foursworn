// Twigs predates the 1.21 tuff palette and registers six blocks that vanilla now
// also has under the same name. Keep the vanilla palette canonical.
const TUFF_DUPLICATES = [
  'twigs:tuff_stairs',
  'twigs:tuff_slab',
  'twigs:tuff_wall',
  'twigs:polished_tuff',
  'twigs:polished_tuff_stairs',
  'twigs:polished_tuff_slab'
]

// The playtest build disables the reborn ritual. The crystal blocks and items stay
// registered by sighmonk-bosses, but they have no recipe and no working summon, so
// keep them out of recipe viewers instead of advertising dead content.
const DISABLED_DRAGON_CRYSTALS = [
  'sighmonk_bosses:dragon_crystal_red',
  'sighmonk_bosses:dragon_crystal_green',
  'sighmonk_bosses:dragon_crystal_blue',
  'sighmonk_bosses:dragon_crystal_purple'
]

// Cross-mod duplicates: keep one canonical item per role, hide dead leftovers.
ServerEvents.tags('item', event => {
  // Create: Ironworks overrides Create's crushed raw tin crushing, so this item
  // has no source of its own and only the Ironworks conversion consumes it.
  event.add('c:hidden_from_recipe_viewers', 'create:crushed_raw_tin')
  // Left behind when enchanting split into Apothic Enchanting; no recipe uses it.
  event.add('c:hidden_from_recipe_viewers', 'apotheosis:ender_lead')
  // Let the Create stone palette accept Alex's Caves limestone.
  event.add('create:stone_types/limestone', 'alexscaves:limestone')
  TUFF_DUPLICATES.forEach(id => event.add('c:hidden_from_recipe_viewers', id))
  DISABLED_DRAGON_CRYSTALS.forEach(id => event.add('c:hidden_from_recipe_viewers', id))
})

ServerEvents.recipes(event => {
  // Identical vanilla texture and 6-for-6 recipe to the Immersive Weathering
  // wall, which also ships the cracked and stonecutting variants.
  event.remove({ id: 'cataclysm:prismarine_brick_wall' })

  // The finished tuff shapes have a vanilla twin; the plain polished block is an
  // intermediate for the Twigs-only bricks, so it keeps a recipe below instead.
  TUFF_DUPLICATES.filter(id => id !== 'twigs:polished_tuff').forEach(id => event.remove({ output: id }))
  event.remove({ id: 'twigs:polished_tuff_stonecutting' })
  event.stonecutting('twigs:polished_tuff', 'minecraft:polished_tuff')
})

