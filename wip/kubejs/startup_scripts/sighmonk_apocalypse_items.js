// The reborn ritual chain is four colours deep: eye -> sigil -> boss -> core ->
// Dragon Crystal. Every item is registered with the colour in its id so the
// server scripts and the Fiw Bosses definitions can address it without a table.
const APOCALYPSE_COLORS = ['red', 'green', 'blue', 'purple']

StartupEvents.registry('item', event => {
  APOCALYPSE_COLORS.forEach(color => {
    event.create(`apocalypse_sigil_${color}`).maxStackSize(16).rarity('rare')
    event.create(`apocalypse_core_${color}`).rarity('epic')
  })
})
