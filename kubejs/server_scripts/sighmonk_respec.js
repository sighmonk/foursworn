// Resets every tree bottom-up and clears the unlock tags, so a re-pick starts from
// the same quest-funded state.
//
// The whole behaviour is opt-in: config/sighmonk.json ships with respec.enabled
// false. The item stays registered so its id never moves (quests and bosses name
// it), but with the switch off a held or creative-given copy only answers with a
// disabled message and changes nothing.
const SIGHMONK_CONFIG = readSighmonkConfig()
const RESPEC_ENABLED = !!(SIGHMONK_CONFIG.respec && SIGHMONK_CONFIG.respec.enabled === true)

function readSighmonkConfig() {
  try {
    return JsonIO.read('config/sighmonk.json') || {}
  } catch (error) {
    console.warn(`[sighmonk] could not read config/sighmonk.json, keeping the respec item off: ${error}`)
    return {}
  }
}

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
const RESET_UNLOCK_TAGS = [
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

ItemEvents.rightClicked('sighmonk:skill_reset', event => {
  const player = event.player
  if (!player || !player.isServerPlayer()) return

  if (!RESPEC_ENABLED) {
    event.cancel()
    player.tell(Text.red('The Echo of Rebirth is disabled in this pack; nothing was reset.'))
    return
  }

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
  RESET_UNLOCK_TAGS.forEach(tag => {
    player.server.runCommandSilent(
      `execute as ${player.username} run tag @s remove ${tag}`
    )
  })

  event.item.shrink(1)
  player.tell(Text.gold('Your skill trees have been reset. Re-pick a class; its points come from quests.'))
  player.server.runCommandSilent(
    `execute as ${player.username} run playsound minecraft:block.beacon.deactivate master @s ~ ~ ~ 0.7 1.4`
  )
})
