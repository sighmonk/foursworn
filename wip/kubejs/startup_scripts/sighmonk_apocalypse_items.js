// The reborn ritual chain is four colours deep: eye -> sigil -> boss -> core ->
// Dragon Crystal. Every item is registered with the colour in its id so the
// server scripts and the Fiw Bosses definitions can address it without a table.
const APOCALYPSE_COLORS = ['red', 'green', 'blue', 'purple']

const APOCALYPSE_SUMMONS = [
  ['red', 'Crimson Apocalypse Summon', 'minecraft:item/nether_star'],
  ['green', 'Verdant Apocalypse Summon', 'minecraft:item/emerald'],
  ['blue', 'Azure Apocalypse Summon', 'minecraft:item/heart_of_the_sea'],
  ['purple', 'Amethyst Apocalypse Summon', 'minecraft:item/amethyst_shard']
]

StartupEvents.registry('item', event => {
  APOCALYPSE_COLORS.forEach(color => {
    event.create(`apocalypse_sigil_${color}`).maxStackSize(16).rarity('rare')
    event.create(`apocalypse_core_${color}`).rarity('epic')
  })

  APOCALYPSE_SUMMONS.forEach(([color, name, texture]) => {
    event.create(`sighmonk:summon_apocalypse_${color}`)
      .displayName(name)
      .rarity('epic')
      .texture(texture)
      .maxStackSize(16)
  })
})
