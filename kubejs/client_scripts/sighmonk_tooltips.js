// Relics 0.12.13 registers the Astral Satchel but ships no en_us entry for it,
// so the inventory, EMI and the research screen fall back to item.relics.astral_satchel.
// Incendium 5.4.4 ships no assets at all (data-only datapack), so every biome it
// adds shows its raw biome.incendium.* key in the debug screen and on the minimap.
ClientEvents.lang('en_us', event => {
  event.add('item.relics.astral_satchel', 'Astral Satchel')

  event.add('biome.incendium.ash_barrens', 'Ash Barrens')
  event.add('biome.incendium.infernal_dunes', 'Infernal Dunes')
  event.add('biome.incendium.inverted_forest', 'Inverted Forest')
  event.add('biome.incendium.quartz_flats', 'Quartz Flats')
  event.add('biome.incendium.toxic_heap', 'Toxic Heap')
  event.add('biome.incendium.volcanic_deltas', 'Volcanic Deltas')
  event.add('biome.incendium.weeping_valley', 'Weeping Valley')
  event.add('biome.incendium.withered_forest', 'Withered Forest')
})

const SIGHMONK_SUMMON_TOOLTIPS = [
  ['sighmonk:summon_wroughtnaut', 'Ferrous Wroughtnaut'],
  ['sighmonk:summon_night_lich', 'Night Lich'],
  ['sighmonk:summon_dead_king', 'The Dead King'],
  ['sighmonk:summon_umvuthi', 'Umvuthi, the Sunbird'],
  ['sighmonk:summon_frostmaw', 'Frostmaw'],
  ['sighmonk:summon_sculptor', 'Tongbi, the Sculptor'],
  ['sighmonk:summon_invoker', 'Invoker'],
  ['sighmonk:summon_netherite_monstrosity', 'Netherite Monstrosity'],
  ['sighmonk:summon_ignis', 'Ignis'],
  ['sighmonk:summon_harbinger', 'The Harbinger'],
  ['sighmonk:summon_ancient_remnant', 'Ancient Remnant'],
  ['sighmonk:summon_luxtructosaurus', 'Luxtructosaurus'],
  ['sighmonk:summon_maledictus', 'Maledictus'],
  ['sighmonk:summon_scylla', 'Scylla'],
  ['sighmonk:summon_leviathan', 'The Leviathan'],
  ['sighmonk:summon_apocalypse_red', 'Echo of Tyros, the Crimson Flame'],
  ['sighmonk:summon_apocalypse_green', 'Lord Pumpkinhead, the Verdant Rot'],
  ['sighmonk:summon_apocalypse_blue', 'Void Blossom, the Azure Bloom'],
  ['sighmonk:summon_apocalypse_purple', 'Ender Guardian, the Violet Warden']
]

ItemEvents.modifyTooltips(event => {
  // Relics paints relic names with an animated per-character gradient (see
  // docs/config.md); the dynamic handler below flattens that line back.
  event.modify('#relics:relic', tooltip => {
    tooltip.dynamic('sighmonk_relic_name')
  })

  event.add('sighmonk:skill_reset', [
    Text.gray('Sneak + right-click to refund all spent skill points'),
    Text.darkGray('Consumed on use')
  ])

  // The four apocalypse summon items are staged in wip/ with their bosses, so
  // skip any id that is not registered in the active pack state. Item.of throws
  // for an unknown id, so ask the registry instead.
  SIGHMONK_SUMMON_TOOLTIPS.forEach(([id, boss]) => {
    if (!Item.exists(id)) return
    event.add(id, [
      Text.gray(`Right-click to summon ${boss}`),
      Text.darkGray('Consumed on use')
    ])
  })
})

ItemEvents.dynamicTooltips('sighmonk_relic_name', event => {
  const name = event.lines.get(0)
  if (name == null) return

  // Every RelicItem is Rarity.EPIC, so LIGHT_PURPLE is its vanilla rarity colour.
  event.lines.set(0, Text.lightPurple(name.getString()))
})
