// Resets every tree bottom-up. Subclass pools are refunded before the class gate
// removes their budget source, and the class pools before the base gate removes
// theirs. Re-picking a class restores its tree budget.
const SKILL_RESET_ORDER = [
  'melee_skirmisher',
  'melee_juggernaut',
  'ranger_gunner',
  'ranger_marksman',
  'summoner_fighter',
  'summoner_artillery',
  'arcanist_spellslinger',
  'arcanist_archmage',
  'melee',
  'ranger',
  'summoner',
  'arcanist',
  'dragon',
  'base'
]

ItemEvents.rightClicked('sighmonk:skill_reset', event => {
  const player = event.player
  if (!player || !player.isServerPlayer()) return

  if (!player.isShiftKeyDown()) {
    player.tell(Text.gold('Sneak + right-click to reset every skill tree.'))
    return
  }

  event.cancel()
  SKILL_RESET_ORDER.forEach(category => {
    player.server.runCommandSilent(
      `execute as ${player.username} run puffish_skills skills reset @s ${category}`
    )
  })

  event.item.shrink(1)
  player.tell(Text.gold('Your skill trees have been reset. Re-pick a class to restore its tree points.'))
  player.server.runCommandSilent(
    `execute as ${player.username} run playsound minecraft:block.beacon.deactivate master @s ~ ~ ~ 0.7 1.4`
  )
})
