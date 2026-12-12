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
