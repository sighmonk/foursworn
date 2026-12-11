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
// "found 71 bytes extra". Pins never survive a logout: they are dropped from the saved
// data on quit and re-created in game, once the client knows the quest.
let pinnedStore

// Rhino rejects const/let inside a try block ("redeclaration of var"), so every local
// is declared with var at the top of its function and only assigned afterwards.
function pinnedData(server) {
  if (pinnedStore) return pinnedStore
  var pinClass
  var pinHandler
  var pinField
  try {
    pinClass = Java.loadClass('earth.terrarium.heracles.common.handlers.pinned.PinnedQuestHandler')
    pinHandler = pinClass.read(server)
    pinField = pinHandler.getClass().getDeclaredField('pinned')
    pinField.setAccessible(true)
    pinnedStore = { handler: pinHandler, map: pinField.get(pinHandler) }
  } catch (error) {
    if (!hudWarned) {
      console.warn(`[sighmonk] pinned quest data unavailable: ${error}`)
      hudWarned = true
    }
    pinnedStore = null
  }
  return pinnedStore
}

function dropPin(server, uuid) {
  var pinData = pinnedData(server)
  if (!pinData || !uuid) return
  try {
    pinData.map.remove(uuid)
    pinData.handler.setDirty()
  } catch (error) {
    console.warn(`[sighmonk] could not drop pin: ${error}`)
  }
}

// Heals worlds saved before a pin was scoped to one session.
ServerEvents.loaded(event => {
  var pinData = pinnedData(event.server)
  if (!pinData) return
  pinData.map.clear()
  pinData.handler.setDirty()
})

PlayerEvents.loggedOut(event => {
  const player = event.player || event.entity
  if (!player || !player.isServerPlayer()) return
  dropPin(player.server, player.uuid)
})

const JOIN_GRACE_TICKS = 100
const joinedAt = new Map()

PlayerEvents.loggedIn(event => {
  const player = event.entity
  if (!player || !player.isServerPlayer()) return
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
