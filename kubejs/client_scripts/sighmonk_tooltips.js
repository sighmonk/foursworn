ItemEvents.modifyTooltips(event => {
  event.add('sighmonk:skill_reset', [
    Text.gray('Sneak + right-click to refund all spent skill points'),
    Text.darkGray('Consumed on use')
  ])
})
