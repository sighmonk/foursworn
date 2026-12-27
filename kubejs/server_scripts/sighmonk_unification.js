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

// Twigs duplicates with the same display name that Immersive Weathering already
// covers with a full set or weathering system. Keep the Immersive Weathering
// versions canonical and hide/remove the Twigs leftovers.
const TWIGS_IMMERSIVE_DUPLICATES = [
  'twigs:cut_amethyst',
  'twigs:cracked_bricks',
  'twigs:mossy_bricks',
  'twigs:mossy_brick_slab',
  'twigs:mossy_brick_stairs',
  'twigs:mossy_brick_wall'
]

// Cross-mod duplicates: keep one canonical item per role, hide dead leftovers.
ServerEvents.tags('item', event => {
  // Create: Ironworks overrides Create's crushed raw tin crushing, so this item
  // has no source of its own and only the Ironworks conversion consumes it.
  event.add('c:hidden_from_recipe_viewers', 'create:crushed_raw_tin')
  // Left behind when enchanting split into Apothic Enchanting; no recipe uses it.
  event.add('c:hidden_from_recipe_viewers', 'apotheosis:ender_lead')
  // Identical recipe to the Immersive Weathering wall and no unique role.
  event.add('c:hidden_from_recipe_viewers', 'cataclysm:prismarine_brick_wall')
  // Let the Create stone palette accept Alex's Caves limestone.
  event.add('create:stone_types/limestone', 'alexscaves:limestone')
  TUFF_DUPLICATES.forEach(id => event.add('c:hidden_from_recipe_viewers', id))
  TWIGS_IMMERSIVE_DUPLICATES.forEach(id => event.add('c:hidden_from_recipe_viewers', id))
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

  TWIGS_IMMERSIVE_DUPLICATES.forEach(id => event.remove({ output: id }))

  // Cataclysm's prismarine brick wall duplicates Immersive Weathering's wall.
  event.remove({ output: 'cataclysm:prismarine_brick_wall' })

  // Ecologics thin ice is worldgen-only now; the renamed block survives, the
  // duplicate ice recipe goes to Immersive Weathering's Thin Ice.
  event.remove({ output: 'ecologics:thin_ice' })

  // Regions Unexplored's Mossy Rock keeps the smelting/blasting recipes; the
  // duplicate stone + vine shapeless recipe belongs to Immersive Weathering.
  event.remove({ id: 'regions_unexplored:mossy_stone' })
})

