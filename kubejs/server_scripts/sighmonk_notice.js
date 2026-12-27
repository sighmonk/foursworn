// One-time chat notice for the optional shader and Distant Horizons toggles.
// The flag lives in player persistent data, so each player sees it once.

const OPTIONAL_VISUALS_NOTICE = 'sighmonk_optional_visuals_notice'
const NOTICE_DELAY_TICKS = 100
const pendingNotices = new Map()

function noticeKey(player) {
  return player.uuid.toString()
}

PlayerEvents.loggedIn(event => {
  const player = event.entity
  if (!player || !player.isServerPlayer()) return
  if (player.persistentData.getBoolean(OPTIONAL_VISUALS_NOTICE)) return
  pendingNotices.set(noticeKey(player), player.server.tickCount + NOTICE_DELAY_TICKS)
})

PlayerEvents.loggedOut(event => {
  const player = event.player || event.entity
  if (player) pendingNotices.delete(noticeKey(player))
})

ServerEvents.tick(event => {
  if (pendingNotices.size === 0) return
  const now = event.server.tickCount
  event.server.players.forEach(player => {
    const key = noticeKey(player)
    const due = pendingNotices.get(key)
    if (due === undefined || now < due) return
    pendingNotices.delete(key)
    player.persistentData.putBoolean(OPTIONAL_VISUALS_NOTICE, true)
    player.tell(Text.gold('Shaders and Distant Horizons are installed, but both are off by default.'))
    player.tell(Text.gray('Shaders: press F7 or open Options > Video Settings > Shader Packs.'))
    player.tell(Text.gray('Distant Horizons: Options > Video Settings > Distant Horizons > Enable Rendering.'))
  })
})
