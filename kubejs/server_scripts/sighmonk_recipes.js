// The Echo of Rebirth is opt-in: config/sighmonk.json ships with respec.enabled
// false, and with the switch off the recipe is never registered, so no recipe
// viewer can show a way to craft it. JsonIO resolves the path against the game
// directory, where the pack drops config/.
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

ServerEvents.recipes(event => {
  if (!RESPEC_ENABLED) {
    console.info('[sighmonk] respec item disabled by config/sighmonk.json, skipping its recipe')
    return
  }

  event.shaped('sighmonk:skill_reset', [
    'ENE',
    'NSN',
    'ENE'
  ], {
    E: 'minecraft:echo_shard',
    N: 'minecraft:netherite_ingot',
    S: 'minecraft:nether_star'
  })
})
