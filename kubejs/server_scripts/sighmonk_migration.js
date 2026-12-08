// One-time migration for saves created before the tree rework. The old class
// trees used 3 starting points and category unlocks; the new economy funds them
// from 7-point gate sources. Reset bottom-up once, then clear the legacy starting
// source so the new budget cannot be overspent.
const MIGRATION_RESET_ORDER = [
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
  'base'
]
const CLASS_CATEGORIES = [
  'melee', 'ranger', 'summoner', 'arcanist',
  'melee_skirmisher', 'melee_juggernaut',
  'ranger_gunner', 'ranger_marksman',
  'summoner_fighter', 'summoner_artillery',
  'arcanist_spellslinger', 'arcanist_archmage'
]
const MIGRATED = 'sighmonk_starting_migrated'

PlayerEvents.loggedIn(event => {
  const player = event.entity
  if (!player || !player.isServerPlayer()) return

  const data = player.persistentData
  if (data.getBoolean(MIGRATED)) return

  MIGRATION_RESET_ORDER.forEach(category => {
    player.server.runCommandSilent(
      `execute as ${player.username} run puffish_skills skills reset @s ${category}`
    )
  })
  CLASS_CATEGORIES.forEach(category => {
    player.server.runCommandSilent(
      `execute as ${player.username} run puffish_skills points set @s ${category} 0 puffish_skills:starting`
    )
  })

  data.putBoolean(MIGRATED, true)
})
