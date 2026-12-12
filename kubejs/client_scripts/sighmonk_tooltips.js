// Relics 0.12.13 registers the Astral Satchel but ships no en_us entry for it,
// so the inventory, EMI and the research screen fall back to item.relics.astral_satchel.
ClientEvents.lang('en_us', event => {
  event.add('item.relics.astral_satchel', 'Astral Satchel')
})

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
})

ItemEvents.dynamicTooltips('sighmonk_relic_name', event => {
  const name = event.lines.get(0)
  if (name == null) return

  // Every RelicItem is Rarity.EPIC, so LIGHT_PURPLE is its vanilla rarity colour.
  event.lines.set(0, Text.lightPurple(name.getString()))
})
