// Counts every displayed advancement and feeds the Heracles threshold chain.
// Recipe advancements are ignored so the counter follows the advancement screen.
// The advancement event is instant; the periodic recount self-heals if the event
// never fires.
const THRESHOLDS = [
  5, 15, 30, 50, 75, 105, 140, 180, 225, 275,
  330, 390, 450, 510, 570, 630, 690, 750, 805, 855
]
const KEY = 'sighmonk_advancements'
const INIT = 'sighmonk_adv_init'
const QUEST_INTERVAL = 200
const RECOUNT_INTERVAL = 1200

let warnedEvent = false
let warnedRecount = false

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

function progressQuests(player) {
  const count = player.persistentData.getInt(KEY) || 0
  THRESHOLDS.forEach(threshold => {
    if (count >= threshold) {
      player.server.runCommandSilent(
        `execute as ${player.username} run heracles dummy sighmonk_adv_${threshold}`
      )
    }
  })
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
