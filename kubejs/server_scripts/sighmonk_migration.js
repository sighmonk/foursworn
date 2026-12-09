const MIGRATED = 'sighmonk_progression_v3'
const ERASE_ORDER = [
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
  'arcanist'
]
const RESET_ORDER = ['dragon', 'base']
const LEGACY_SUBCLASSES = [
  'melee_skirmisher', 'melee_juggernaut',
  'ranger_gunner', 'ranger_marksman',
  'summoner_fighter', 'summoner_artillery',
  'arcanist_spellslinger', 'arcanist_archmage'
]
const CLASSES = ['melee', 'ranger', 'summoner', 'arcanist']
const UNLOCK_TAGS = [
  'sighmonk_class_melee',
  'sighmonk_class_ranger',
  'sighmonk_class_summoner',
  'sighmonk_class_arcanist',
  'sighmonk_pending_training_melee',
  'sighmonk_pending_training_ranger',
  'sighmonk_pending_training_summoner',
  'sighmonk_pending_training_arcanist',
  'sighmonk_tree_melee_skirmisher',
  'sighmonk_tree_melee_juggernaut',
  'sighmonk_tree_ranger_gunner',
  'sighmonk_tree_ranger_marksman',
  'sighmonk_tree_summoner_fighter',
  'sighmonk_tree_summoner_artillery',
  'sighmonk_tree_arcanist_spellslinger',
  'sighmonk_tree_arcanist_archmage'
]

// One-time migration to the quest-funded progression: the Adventurer tree and
// quests pay every class and subclass point, while dragon points only open class
// gates. Erase the class and subclass pools bottom-up, reset the dragon and
// Adventurer trees, then clear the old sources and unlock tags.
PlayerEvents.loggedIn(event => {
  const player = event.entity
  if (!player || !player.isServerPlayer()) return

  const data = player.persistentData
  if (data.getBoolean(MIGRATED)) return

  ERASE_ORDER.forEach(category => {
    player.server.runCommandSilent(
      `execute as ${player.username} run puffish_skills category erase @s ${category}`
    )
  })
  RESET_ORDER.forEach(category => {
    player.server.runCommandSilent(
      `execute as ${player.username} run puffish_skills skills reset @s ${category}`
    )
  })

  LEGACY_SUBCLASSES.forEach(category => {
    player.server.runCommandSilent(
      `execute as ${player.username} run puffish_skills points set @s ${category} 0 sighmonk:dragon_sub_${category}`
    )
    player.server.runCommandSilent(
      `execute as ${player.username} run puffish_skills points set @s ${category} 0 sighmonk:class_${category}`
    )
    player.server.runCommandSilent(
      `execute as ${player.username} run puffish_skills points set @s ${category} 0 puffish_skills:starting`
    )
  })
  CLASSES.forEach(category => {
    player.server.runCommandSilent(
      `execute as ${player.username} run puffish_skills points set @s ${category} 0 sighmonk:dragon_class_${category}`
    )
    player.server.runCommandSilent(
      `execute as ${player.username} run puffish_skills points set @s ${category} 0 sighmonk:dragon_training_${category}`
    )
    player.server.runCommandSilent(
      `execute as ${player.username} run puffish_skills points set @s ${category} 0 puffish_skills:starting`
    )
  })
  UNLOCK_TAGS.forEach(tag => {
    player.server.runCommandSilent(
      `execute as ${player.username} run tag @s remove ${tag}`
    )
  })
  player.server.runCommandSilent(
    `execute as ${player.username} run puffish_skills points set @s dragon 0 sighmonk:adventurer_awakening`
  )
  player.server.runCommandSilent(
    `execute as ${player.username} run puffish_skills points set @s base 0 puffish_skills:starting`
  )

  data.putBoolean(MIGRATED, true)
})
