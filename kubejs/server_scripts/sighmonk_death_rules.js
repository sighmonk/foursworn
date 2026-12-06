// Death rules for the Sighmonk pack. Mirrors docs/config.md - change both together.
ServerEvents.loaded(event => {
  event.server.runCommandSilent('gamerule keepInventory true')
  event.server.runCommandSilent('gamerule doImmediateRespawn false')
})

PlayerEvents.respawned(event => {
  if (event.isEndConquered()) return

  const player = event.player
  player.setHealth(10)
  player.kjs$setFoodLevel(20)
  player.kjs$setSaturation(0)
  player.kjs$setXp(0)
  player.kjs$setXpLevel(0)
})
