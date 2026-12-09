// Cross-mod duplicates: keep one canonical item per role, hide dead leftovers.
ServerEvents.tags('item', event => {
  // Create: Ironworks overrides Create's crushed raw tin crushing, so this item
  // has no source of its own and only the Ironworks conversion consumes it.
  event.add('c:hidden_from_recipe_viewers', 'create:crushed_raw_tin')
  // Left behind when enchanting split into Apothic Enchanting; no recipe uses it.
  event.add('c:hidden_from_recipe_viewers', 'apotheosis:ender_lead')
  // Let the Create stone palette accept Alex's Caves limestone.
  event.add('create:stone_types/limestone', 'alexscaves:limestone')
})

ServerEvents.recipes(event => {
  // Identical vanilla texture and 6-for-6 recipe to the Immersive Weathering
  // wall, which also ships the cracked and stonecutting variants.
  event.remove({ id: 'cataclysm:prismarine_brick_wall' })
})
