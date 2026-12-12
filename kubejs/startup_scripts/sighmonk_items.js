// The respec token is a plain item: right-click behaviour lives in the server script.
StartupEvents.registry('item', event => {
  event.create('sighmonk:skill_reset')
    .displayName('Echo of Rebirth')
    .rarity('rare')
    .texture('minecraft:item/echo_shard')
    .unstackable()
})
