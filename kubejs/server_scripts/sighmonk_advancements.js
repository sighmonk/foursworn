// Counts every displayed advancement and publishes the total to Heracles.
// Recipe advancements are ignored so the counter follows the advancement screen.
// The advancement event is instant; the periodic recount self-heals if the event
// never fires.
//
// persistentData is the only counter. It is mirrored into the `sighmonk:advancements`
// custom stat (registered in startup_scripts/sighmonk_stats.js) because Heracles has no
// task that can read persistentData: `heracles:stat` reads Stats.CUSTOM, and Heracles
// re-reads that stat when a player's stat is awarded, which is what updates the quests.
const STAT_ID = 'sighmonk:advancements'
const KEY = 'sighmonk_advancements'
const INIT = 'sighmonk_adv_init'
const QUEST_INTERVAL = 200
const RECOUNT_INTERVAL = 1200

let warnedEvent = false
let warnedRecount = false
let warnedStat = false
let advancementStat = null

function isCounted(holder) {
  let id
  try {
    id = String(holder.id())
  } catch (error) {
    return false
  }
  if (id.includes(':recipes/')) return false

  // display() is an Optional. If a mapping is missing, count the advancement
  // instead of dropping it: a too-high count is harmless, a missing one stalls.
  try {
    // let, not const: KubeJS' Rhino rejects a const declared directly in a try block.
    let display = holder.value().display()
    if (display == null) return true
    return display.isPresent()
  } catch (error) {
    return true
  }
}

function countExisting(player) {
  let count = 0
  try {
    player.server.advancements.allAdvancements.forEach(holder => {
      try {
        if (!isCounted(holder)) return
        if (player.advancements.getOrStartProgress(holder).isDone()) count++
      } catch (ignored) {
      }
    })
  } catch (error) {
    if (!warnedRecount) {
      console.warn(`[sighmonk] Could not recount advancements: ${error}`)
      warnedRecount = true
    }
  }
  return count
}

function resolveStat() {
  if (advancementStat) return advancementStat
  // let, not const: KubeJS' Rhino rejects a const declared directly in a try block.
  let stats = Java.loadClass('net.minecraft.stats.Stats')
  let resourceLocation = Java.loadClass('net.minecraft.resources.ResourceLocation')
  advancementStat = stats.CUSTOM.get(resourceLocation.parse(STAT_ID))
  return advancementStat
}

function progressQuests(player) {
  const count = player.persistentData.getInt(KEY) || 0
  try {
    let stat = resolveStat()
    if (player.stats.get(stat) !== count) player.stats.set(stat, count)
    // Writing the stat does not tell Heracles. Awarding it at zero runs the stat award
    // hook that re-reads the value, and it is also what feeds the next quest once the
    // previous reward is claimed.
    player.awardStat(stat, 0)
  } catch (error) {
    if (!warnedStat) {
      console.warn(`[sighmonk] Could not publish the advancement stat: ${error}`)
      warnedStat = true
    }
  }
}

function seed(player, currentAdvancement) {
  const data = player.persistentData
  if (data.getBoolean(INIT)) return

  let count = countExisting(player)
  if (currentAdvancement) count = Math.max(0, count - 1)
  data.putInt(KEY, count)
  data.putBoolean(INIT, true)
}

function resync(player) {
  seed(player, false)
  const data = player.persistentData
  const counted = countExisting(player)
  if (counted > (data.getInt(KEY) || 0)) {
    data.putInt(KEY, counted)
    progressQuests(player)
  }
}

PlayerEvents.advancement(event => {
  const player = event.entity
  if (!player || !player.isServerPlayer()) return

  try {
    if (!isCounted(event.advancement.holder())) return
  } catch (error) {
    if (!warnedEvent) {
      console.warn(`[sighmonk] Advancement bridge unavailable: ${error}`)
      warnedEvent = true
    }
    return
  }

  seed(player, true)
  const data = player.persistentData
  data.putInt(KEY, (data.getInt(KEY) || 0) + 1)
  progressQuests(player)
})

PlayerEvents.loggedIn(event => {
  const player = event.entity
  if (!player || !player.isServerPlayer()) return

  resync(player)
  progressQuests(player)
})

let advancementTicks = 0

ServerEvents.tick(event => {
  advancementTicks++
  if (advancementTicks % QUEST_INTERVAL !== 0) return

  const recount = advancementTicks % RECOUNT_INTERVAL === 0
  event.server.players.forEach(player => {
    if (!player || !player.isServerPlayer()) return
    if (recount) {
      resync(player)
    } else {
      progressQuests(player)
    }
  })
})
