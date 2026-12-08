// Counts every displayed advancement and feeds the Heracles threshold chain.
// Recipe advancements are ignored so the counter follows the advancement screen.
const THRESHOLDS = [
  5, 15, 30, 50, 75, 105, 140, 180, 225, 275,
  330, 390, 450, 510, 570, 630, 690, 750, 805, 855
]
const KEY = 'sighmonk_advancements'
const INIT = 'sighmonk_adv_init'

function countExisting(player) {
  let count = 0
  try {
    player.server.advancements.allAdvancements.forEach(holder => {
      try {
        if (!holder.value().display().isPresent()) return
        if (player.advancements.getOrStartProgress(holder).isDone()) count++
      } catch (ignored) {
      }
    })
  } catch (error) {
    console.warn(`[sighmonk] Could not seed the advancement count: ${error}`)
    return 0
  }
  return count
}

function ensureSeeded(player, currentAdvancement) {
  const data = player.persistentData
  if (data.getBoolean(INIT)) return

  let count = countExisting(player)
  if (currentAdvancement) count = Math.max(0, count - 1)
  data.putInt(KEY, count)
  data.putBoolean(INIT, true)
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

let warned = false

PlayerEvents.advancement(event => {
  const player = event.entity
  if (!player || !player.isServerPlayer()) return

  let id
  let displayed
  try {
    id = String(event.advancement.holder().id())
    displayed = event.advancement.advancement().display().isPresent()
  } catch (error) {
    if (!warned) {
      console.warn(`[sighmonk] Advancement bridge unavailable: ${error}`)
      warned = true
    }
    return
  }

  if (!displayed || id.includes(':recipes/')) return

  ensureSeeded(player, true)
  const data = player.persistentData
  data.putInt(KEY, (data.getInt(KEY) || 0) + 1)
  progressQuests(player)
})

PlayerEvents.loggedIn(event => {
  const player = event.entity
  if (!player || !player.isServerPlayer()) return

  ensureSeeded(player, false)
  progressQuests(player)
})

let ticks = 0

ServerEvents.tick(event => {
  ticks++
  if (ticks % 100 !== 0) return

  event.server.players.forEach(player => {
    if (!player || !player.isServerPlayer()) return
    ensureSeeded(player, false)
    progressQuests(player)
  })
})
