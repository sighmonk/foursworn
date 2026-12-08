// Bridges quest progress that Heracles cannot read from an inventory snapshot.
// The matching quests are hidden: IN_PROGRESS from the first join, so a bridge
// can fire at any time without being swallowed by a dependency.

const BLAZE_ROD = 'minecraft:blaze_rod'
const BLAZE_TARGET = 12
const BLAZE_DUMMY = 'sighmonk_blaze_rods'

const FACTORY_ITEM = 'create:andesite_alloy'
const FACTORY_TARGET = 1000
const FACTORY_DUMMY = 'sighmonk_factory_output'

const SUMMONER_SHARED = ['root_summoner', 'summoner_core_1', 'summoner_core_2']

const SUMMONER_BRANCHES = [
  {
    category: 'summoner_fighter',
    skills: ['summoner_fighter_root', 'summoner_fighter_1', 'summoner_fighter_2', 'summoner_fighter_3', 'summoner_fighter_4']
  },
  {
    category: 'summoner_artillery',
    skills: ['summoner_artillery_root', 'summoner_artillery_1', 'summoner_artillery_2', 'summoner_artillery_3', 'summoner_artillery_4']
  }
]

function progress(player, value) {
  player.server.runCommandSilent(`execute as ${player.username} run heracles dummy ${value}`)
}

function addCount(player, key, count, target, dummy) {
  const data = player.persistentData
  const total = (data.getInt(key) || 0) + count
  data.putInt(key, total)
  if (total >= target) progress(player, dummy)
}

function checkCounters(player) {
  const data = player.persistentData
  if ((data.getInt('sighmonk_blaze_rods') || 0) >= BLAZE_TARGET) progress(player, BLAZE_DUMMY)
  if ((data.getInt('sighmonk_factory_output') || 0) >= FACTORY_TARGET) progress(player, FACTORY_DUMMY)
}

let skillsApi
let resourceLocation
let summonerBridgeWarned = false

function allUnlocked(player, categoryId, skillIds) {
  const category = skillsApi.getCategory(resourceLocation.parse(categoryId))
  if (category.isEmpty()) return false

  const tree = category.get()
  for (const id of skillIds) {
    const skill = tree.getSkill(id)
    if (skill.isEmpty()) return false
    if (String(skill.get().getState(player)) !== 'UNLOCKED') return false
  }
  return true
}

function summonerComplete(player) {
  try {
    if (!skillsApi) skillsApi = Java.loadClass('net.puffish.skillsmod.api.SkillsAPI')
    if (!resourceLocation) resourceLocation = Java.loadClass('net.minecraft.resources.ResourceLocation')

    if (!allUnlocked(player, 'summoner', SUMMONER_SHARED)) return false
    for (const branch of SUMMONER_BRANCHES) {
      if (allUnlocked(player, branch.category, branch.skills)) return true
    }
    return false
  } catch (error) {
    if (!summonerBridgeWarned) {
      console.warn(`[sighmonk] Summoner quest bridge unavailable: ${error}`)
      summonerBridgeWarned = true
    }
    return false
  }
}

ItemEvents.pickedUp(event => {
  const player = event.entity
  if (!player || !player.isServerPlayer()) return

  const stack = event.item
  if (!stack || stack.isEmpty()) return

  if (stack.id === BLAZE_ROD) {
    addCount(player, 'sighmonk_blaze_rods', stack.count, BLAZE_TARGET, BLAZE_DUMMY)
  }
  if (stack.id === FACTORY_ITEM) {
    addCount(player, 'sighmonk_factory_output', stack.count, FACTORY_TARGET, FACTORY_DUMMY)
  }

  const data = player.persistentData
  if (!data.getBoolean('sighmonk_first_pickup')) {
    data.putBoolean('sighmonk_first_pickup', true)
    progress(player, 'sighmonk_first_pickup')
  }
})

PlayerEvents.loggedIn(event => {
  const player = event.entity
  if (!player || !player.isServerPlayer()) return

  checkCounters(player)
  if (summonerComplete(player)) progress(player, 'sighmonk_summoner_complete')
})

let questTicks = 0

ServerEvents.tick(event => {
  questTicks++
  if (questTicks % 100 !== 0) return

  event.server.players.forEach(player => {
    checkCounters(player)
    if (summonerComplete(player)) progress(player, 'sighmonk_summoner_complete')
  })
})
