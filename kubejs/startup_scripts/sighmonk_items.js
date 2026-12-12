// The respec token is a plain item: right-click behaviour lives in the server script.
// It is registered even when config/sighmonk.json disables it, because quests and Fiw
// Bosses reference the id; the gate sits in sighmonk_recipes.js and sighmonk_respec.js.
StartupEvents.registry('item', event => {
  event.create('sighmonk:skill_reset')
    .displayName('Echo of Rebirth')
    .rarity('rare')
    .texture('minecraft:item/echo_shard')
    .unstackable()
})
