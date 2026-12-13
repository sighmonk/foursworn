// Keeps the Heracles pinned-quest HUD on the active quest. The mod only shows
// quests the player pins by hand; this script pins the deepest available quest
// of the current chapter and moves the pin when that quest completes.

const CHAPTERS = [
  'Awakening',
  'Hearth and Trade',
  'Beneath the Stone',
  'The Burning Gate',
  'The Long Night',
  'Mastery',
  'Bosses',
  'Collector',
  'Tutorials'
]

let handlers
let hudWarned = false
const depths = new Map()

function heracles() {
  if (handlers) return handlers
  handlers = {
    quests: Java.loadClass('earth.terrarium.heracles.common.handlers.quests.QuestHandler'),
    progress: Java.loadClass('earth.terrarium.heracles.common.handlers.progress.QuestProgressHandler'),
    pinned: Java.loadClass('earth.terrarium.heracles.common.handlers.pinned.PinnedQuestHandler')
  }
  return handlers
}

function earlier(candidate, current) {
  if (!current) return true
  if (candidate.y !== current.y) return candidate.y < current.y
  return candidate.x < current.x
}

// Longest chain of prerequisites below a quest. The HUD prefers the deepest
// available quest, so the main route wins over the side branches of a chapter.
function depth(quests, id, seen) {
  if (depths.has(id)) return depths.get(id)
  const quest = quests.get(id)
  if (!quest || quest.dependencies().isEmpty()) {
    depths.set(id, 0)
    return 0
  }
  if (!seen) seen = new Set()
  if (seen.has(id)) return 0
  seen.add(id)

  let value = 0
  quest.dependencies().forEach(dependency => {
    value = Math.max(value, depth(quests, dependency, seen) + 1)
  })
  depths.set(id, value)
  return value
}

function activeQuest(player, api) {
  const progress = api.progress.getProgress(player.server, player.uuid)
  const quests = api.quests.quests()

  for (const group of CHAPTERS) {
    let ready = null
    let fallback = null

    quests.entrySet().forEach(entry => {
      const id = entry.getKey()
      const quest = entry.getValue()
      if (!quest.display().groups().containsKey(group)) return
      if (progress.isComplete(id)) return

      const position = quest.display().position(group)
      const candidate = { id: id, x: position.x(), y: position.y(), depth: depth(quests, id) }
      if (earlier(candidate, fallback)) fallback = candidate

      let dependenciesDone = true
      quest.dependencies().forEach(dependency => {
        if (!progress.isComplete(dependency)) dependenciesDone = false
      })
      if (!dependenciesDone) return
      if (!ready || candidate.depth > ready.depth || (candidate.depth === ready.depth && earlier(candidate, ready))) {
        ready = candidate
      }
    })

    if (ready) return ready.id
    if (fallback) return fallback.id
  }
  return null
}

// KubeJS' Rhino throws "redeclaration of var" for a const declared directly in a
// try block, so the pinned-quest work lives in its own function and only the call
// is guarded.
function pinActiveQuest(player) {
  const api = heracles()
  const pinned = api.pinned.getPinned(player)
  const previous = player.persistentData.getString('sighmonk_auto_pin')
  const ownsPin = pinned.size() === 0 || (pinned.size() === 1 && pinned.contains(previous))
  if (!ownsPin) return

  const next = activeQuest(player, api)
  if (!next) return
  if (pinned.size() === 1 && pinned.contains(next)) return

  pinned.clear()
  pinned.add(next)
  api.pinned.sync(player)
  player.persistentData.putString('sighmonk_auto_pin', next)
}

function updatePin(player) {
  try {
    pinActiveQuest(player)
  } catch (error) {
    if (!hudWarned) {
      console.warn(`[sighmonk] quest HUD unavailable: ${error}`)
      hudWarned = true
    }
  }
}

// Heracles ships SyncQuests and PinnedQuests in the same join batch, and the client
// decodes PinnedQuests before it applies the quest list. A pin that exists at login
// therefore makes the decoder skip the progress NBT and disconnects the player with
// "found N bytes extra". Heracles syncs from the login event before this script runs, so
// the saved list is also dropped on world load (see below) and kept empty here.
let pinnedClass

// KubeJS installs a Rhino ClassShutter, so a wrapped Java object has no getClass() and
// reflection cannot reach PinnedQuestHandler's private map. The public API is enough:
// getPinned(player) hands back the live set and read(server) the SavedData to dirty.
function heraclesPins() {
  if (!pinnedClass) {
    pinnedClass = Java.loadClass('earth.terrarium.heracles.common.handlers.pinned.PinnedQuestHandler')
  }
  return pinnedClass
}

function clearPin(server, player) {
  try {
    var pins = heraclesPins().getPinned(player)
    if (pins.size() === 0) return
    pins.clear()
    heraclesPins().read(server).setDirty()
  } catch (error) {
    console.warn(`[sighmonk] could not clear pin: ${error}`)
  }
}

// Heracles reads the saved pin list when the first player joins and sends it in the same
// tick as the quest list, before the client can decode it, so one saved pin makes the
// world unjoinable. A crash skips the logout clear, and a playtest is all crashes, so the
// list is dropped from disk after the worlds load and before anybody joins. That makes a
// pin session state, which is what it is.
const PIN_FILE = 'data/heracles_pinned_quests.dat'

ServerEvents.loaded(event => {
  try {
    var files = Java.loadClass('java.nio.file.Files')
    var resources = Java.loadClass('net.minecraft.world.level.storage.LevelResource')
    var pinFile = event.server.getWorldPath(resources.ROOT).resolve(PIN_FILE)
    files.deleteIfExists(pinFile)
  } catch (error) {
    console.warn(`[sighmonk] could not drop the saved pin list: ${error}`)
  }
})

// A world saved while the pin survived a logout heals on the next join.
PlayerEvents.loggedOut(event => {
  const player = event.player || event.entity
  if (!player || !player.isServerPlayer()) return
  clearPin(player.server, player)
})

const JOIN_GRACE_TICKS = 100
const joinedAt = new Map()

PlayerEvents.loggedIn(event => {
  const player = event.entity
  if (!player || !player.isServerPlayer()) return
  clearPin(player.server, player)
  joinedAt.set(player.uuid.toString(), player.server.tickCount)
})

let hudTicks = 0

ServerEvents.tick(event => {
  hudTicks++
  if (hudTicks % 100 !== 0) return
  const now = event.server.tickCount
  event.server.players.forEach(player => {
    const key = player.uuid.toString()
    const since = joinedAt.get(key)
    if (since === undefined) {
      joinedAt.set(key, now)
      return
    }
    if (now - since < JOIN_GRACE_TICKS) return
    updatePin(player)
  })
})
