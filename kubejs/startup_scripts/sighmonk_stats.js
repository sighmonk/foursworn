// Custom stat that mirrors the advancement counter for Heracles.
// sighmonk_advancements.js keeps the count in persistentData and writes it here, and
// Heracles' `heracles:stat` task reads it, so the hunter quests show `current / target`.
// The id has to exist in `minecraft:custom_stat`; an unregistered id is dropped with a
// warning when the player's stats file loads, so this registration is not optional.
StartupEvents.registry('custom_stat', event => {
  event.create('sighmonk:advancements')
})
