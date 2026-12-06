// Bridges Iron's Spellbooks casts into the Awakening quest dummy tasks.
// Heracles only progresses quests that are currently unlocked, so a cast made
// before the quest is available is ignored instead of completing it out of order.

const SUMMON_SPELLS = [
  'irons_spellbooks:raise_dead',
  'irons_spellbooks:summon_vex',
  'irons_spellbooks:summon_horse',
  'irons_spellbooks:summon_polar_bear',
  'irons_spellbooks:summon_swords'
]

ISSEvents.spellOnCast(event => {
  const player = event.entity
  if (!player || !player.isServerPlayer()) return

  const progress = value => player.server.runCommandSilent(
    `execute as ${player.username} run heracles dummy ${value}`
  )

  progress('sighmonk_spell_cast')
  if (SUMMON_SPELLS.indexOf(event.spellId) !== -1) {
    progress('sighmonk_summon_cast')
  }
})
