// One summon item per Eye Hunt boss. The Wither is deliberately absent: it stays
// on the Wither Mausoleum skull altar.
const SIGHMONK_SUMMON_ITEMS = [
  ['wroughtnaut', 'Ferrous Wroughtnaut', 'minecraft:item/iron_ingot'],
  ['night_lich', 'Night Lich', 'minecraft:item/bone'],
  ['dead_king', 'The Dead King', 'minecraft:item/gold_ingot'],
  ['umvuthi', 'Umvuthi, the Sunbird', 'minecraft:item/blaze_powder'],
  ['frostmaw', 'Frostmaw', 'minecraft:item/powder_snow_bucket'],
  ['sculptor', 'Tongbi, the Sculptor', 'minecraft:item/amethyst_shard'],
  ['invoker', 'Invoker', 'minecraft:item/emerald'],
  ['netherite_monstrosity', 'Netherite Monstrosity', 'minecraft:item/netherite_ingot'],
  ['ignis', 'Ignis', 'minecraft:item/blaze_rod'],
  ['harbinger', 'The Harbinger', 'minecraft:item/nether_star'],
  ['ancient_remnant', 'Ancient Remnant', 'minecraft:item/nautilus_shell'],
  ['luxtructosaurus', 'Luxtructosaurus', 'minecraft:item/fire_charge'],
  ['maledictus', 'Maledictus', 'minecraft:item/echo_shard'],
  ['scylla', 'Scylla', 'minecraft:item/heart_of_the_sea'],
  ['leviathan', 'The Leviathan', 'minecraft:item/prismarine_shard']
]

StartupEvents.registry('item', event => {
  SIGHMONK_SUMMON_ITEMS.forEach(([slug, boss, texture]) => {
    event.create(`sighmonk:summon_${slug}`)
      .displayName(`${boss} Summon`)
      .rarity('epic')
      .texture(texture)
      .maxStackSize(16)
  })
})
