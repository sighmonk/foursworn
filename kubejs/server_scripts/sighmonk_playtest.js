// Playtest endgame: the four crystals are crafted from Cataclysm trophies and the
// ritual spawns a real, buffed Ender Dragon instead of the unfinished reborn boss.
// The whole file is playtest-only; scripts/playtest.ps1 -Disable removes it.
const TRIAL_TIER_KEY = 'sighmonk_playtest_tier'
const MAX_TIER = 12
const BASE_HP = 500

const TROPHIES = [
  ['red', 'cataclysm:ignitium_ingot', 'cataclysm:ignis', 'sighmonk_playtest_red'],
  ['green', 'cataclysm:cursium_ingot', 'cataclysm:maledictus', 'sighmonk_playtest_green'],
  ['blue', 'cataclysm:essence_of_the_storm', 'cataclysm:scylla', 'sighmonk_playtest_blue'],
  ['purple', 'cataclysm:gauntlet_of_guard', 'cataclysm:ender_guardian', 'sighmonk_playtest_purple']
]

const SHIM_ID = 'sighmonk_ender_dragon_reborn'
const DRAGON_TAG = 'sighmonk_playtest_dragon'
const SHIM_TAG = 'sighmonk_playtest_shim'
const TIER_PREFIX = 'sighmonk_tier_'
const PORTAL_KEY = 'sighmonk_playtest_portal'
const BOSS_BAR = 'sighmonk_playtest_dragon'
const BOSS_BAR_KEY = 'sighmonk_playtest_boss_bar'

function hpFor(tier) {
  return Math.round(BASE_HP * (1.5 + 0.45 * (tier - 1)))
}

function damageFactor(tier) {
  return 1 + 0.12 * (tier - 1)
}

function scaleFor(tier) {
  return 1 + 0.05 * (tier - 1)
}

function speedFor(tier) {
  return 1 + 0.02 * (tier - 1)
}

function tierOf(entity) {
  const tags = entity.getTags().iterator()
  while (tags.hasNext()) {
    const tag = `${tags.next()}`
    if (tag.startsWith(TIER_PREFIX)) {
      const value = parseInt(tag.substring(TIER_PREFIX.length), 10)
      if (value > 0) return value
    }
  }
  return 0
}

function currentTier(server) {
  const value = server.persistentData.getInt(TRIAL_TIER_KEY) || 1
  return Math.max(1, Math.min(value, MAX_TIER))
}

function dimensionOf(entity) {
  const dimension = entity.level.dimension
  return dimension && dimension.location ? `${dimension.location()}` : `${dimension}`
}

let sighmonkFiwBossesApi = null

function bossIdOf(entity) {
  let fiwBossId = ''
  try {
    if (!sighmonkFiwBossesApi) {
      sighmonkFiwBossesApi = Java.loadClass('com.fiw.fiw_bosses.api.FiwBossesAPI')
    }
    fiwBossId = `${sighmonkFiwBossesApi.getBossId(entity)}`
  } catch (error) {
    console.warn(`[sighmonk] Fiw Bosses API unavailable for the playtest shim: ${error}`)
  }
  if (fiwBossId && fiwBossId !== 'null') return fiwBossId
  const shimName = entity.getCustomName()
  if (shimName && `${shimName.getString()}`.toLowerCase().indexOf('ender dragon reborn') >= 0) return SHIM_ID
  const displayName = entity.getDisplayName()
  return displayName && `${displayName.getString()}`.toLowerCase().indexOf('ender dragon reborn') >= 0 ? SHIM_ID : ''
}

// The ritual closes the exit portal after the boss spawns, and the unfinished mod
// fight never sees our real dragon, so capture the portal blocks now and put them
// back ourselves. Scanning is enough: the exit portal is always at x/z 0.
function capturePortal(level) {
  const positions = []
  for (let x = -4; x <= 4; x++) {
    for (let z = -4; z <= 4; z++) {
      for (let y = 0; y <= 128; y++) {
        if (`${level.getBlock(x, y, z).id}` === 'minecraft:end_portal') {
          positions.push(`${x},${y},${z}`)
        }
      }
    }
  }
  return positions.join(';')
}

function setPortalBlocks(server, block) {
  const stored = server.persistentData.getString(PORTAL_KEY)
  if (!stored) return
  stored.split(';').filter(Boolean).forEach(position => {
    const [x, y, z] = position.split(',')
    server.runCommandSilent(`execute in minecraft:the_end run setblock ${x} ${y} ${z} ${block} replace`)
  })
}

function reopenPortal(server) {
  if (!server.persistentData.getString(PORTAL_KEY)) return
  setPortalBlocks(server, 'minecraft:end_portal')
  server.persistentData.remove(PORTAL_KEY)
}

function closePortal(server) {
  setPortalBlocks(server, 'minecraft:air')
}

// The portal must stay closed for the whole fight. The guard only starts after the
// shim has had time to be swapped for the real dragon, so the two-tick gap between
// capture and summon cannot be mistaken for a finished fight.
let portalGuardDelay = 0
let portalCheckDelay = 0

// KubeJS command helpers return void, so probe the loaded entity list directly.
function findTaggedDragon(server) {
  let found = null
  server.entities.forEach(entity => {
    if (found) return
    if (`${entity.type}` === 'minecraft:ender_dragon' && entity.getTags().contains(DRAGON_TAG)) {
      found = entity
    }
  })
  return found
}

// A command-summoned dragon never joins EndDragonFight, so it gets no vanilla boss
// bar. Keep our own bar on the fight instead and let EDF own the attacks.
function hasTaggedDragon(server) {
  return !!findTaggedDragon(server)
}

function applyTierSetup(server, tier) {
  const selector = `@e[type=minecraft:ender_dragon,tag=${DRAGON_TAG},limit=1]`
  const scale = scaleFor(tier)
  const speed = speedFor(tier)
  const armor = Math.min(4 + 2 * (tier - 1), 16)
  server.runCommandSilent(`scoreboard players set DragonHealth EDFR.config ${hpFor(tier)}`)
  server.runCommandSilent(`scoreboard players set MadThreshold EDFR.config ${Math.floor(hpFor(tier) / 2)}`)
  server.runCommandSilent(`execute in minecraft:the_end run attribute ${selector} minecraft:generic.max_health base set ${hpFor(tier)}`)
  server.runCommandSilent(`execute in minecraft:the_end run attribute ${selector} minecraft:generic.scale base set ${scale}`)
  server.runCommandSilent(`execute in minecraft:the_end run attribute ${selector} minecraft:generic.movement_speed base set ${(0.1 * speed).toFixed(3)}`)
  server.runCommandSilent(`execute in minecraft:the_end run attribute ${selector} minecraft:generic.flying_speed base set ${(0.1 * speed).toFixed(3)}`)
  server.runCommandSilent(`execute in minecraft:the_end run attribute ${selector} minecraft:generic.armor base set ${armor}`)
  // EDF only starts its attack timer once dragonHealth < DragonHealth. Leaving the
  // dragon one point below max makes it engage without changing the tier HP.
  server.runCommandSilent(`execute in minecraft:the_end run data merge entity ${selector} {Health:${hpFor(tier) - 1}f}`)
}

function guardPortal(server) {
  if (portalGuardDelay > 0) {
    portalGuardDelay--
    return
  }
  if (!server.persistentData.getString(PORTAL_KEY)) return
  if (portalCheckDelay > 0) {
    portalCheckDelay--
    return
  }
  portalCheckDelay = 20
  if (hasTaggedDragon(server)) return
  reopenPortal(server)
}

function showDragonBar(server, tier) {
  const health = hpFor(tier)
  const name = `{"text":"Ender Dragon [Tier ${tier}]","color":"light_purple","bold":false,"italic":false,"underlined":false}`
  server.runCommandSilent(`bossbar remove ${BOSS_BAR}`)
  server.runCommandSilent(`bossbar add ${BOSS_BAR} ${name}`)
  server.runCommandSilent(`bossbar set ${BOSS_BAR} color purple`)
  server.runCommandSilent(`bossbar set ${BOSS_BAR} max ${health}`)
  server.runCommandSilent(`bossbar set ${BOSS_BAR} value ${health}`)
  server.runCommandSilent(`bossbar set ${BOSS_BAR} visible true`)
  server.runCommandSilent(`execute in minecraft:the_end run bossbar set ${BOSS_BAR} players @a`)
  server.persistentData.putString(BOSS_BAR_KEY, '1')
  barAttached = true
}

function updateDragonBar(server) {
  server.runCommandSilent(
    `execute in minecraft:the_end store result bossbar ${BOSS_BAR} value run data get entity @e[type=minecraft:ender_dragon,tag=${DRAGON_TAG},limit=1] Health`
  )
  server.runCommandSilent(`execute in minecraft:the_end run bossbar set ${BOSS_BAR} players @a`)
}

function hideDragonBar(server) {
  server.runCommandSilent(`bossbar remove ${BOSS_BAR}`)
  server.persistentData.remove(BOSS_BAR_KEY)
  barAttached = false
}

ServerEvents.recipes(event => {
  TROPHIES.forEach(([color, trophy]) => {
    event.shaped(`sighmonk_bosses:dragon_crystal_${color}`, [
      'GGG',
      'GTG',
      'GEG'
    ], {
      G: 'minecraft:glass',
      T: trophy,
      E: 'minecraft:ender_eye'
    }).id(`sighmonk:dragon_crystal_${color}`)
  })
})

// The quest dummy is shared credit: every player near the kill counts, no
// killing blow needed.
function creditTrophy(dummy) {
  return event => {
    const server = event.entity.server
    if (!server) return
    const { x, y, z } = event.entity
    server.runCommandSilent(
      `execute in ${dimensionOf(event.entity)} positioned ${x} ${y} ${z} as @a[distance=..64] run heracles dummy ${dummy}`
    )
  }
}

EntityEvents.death('cataclysm:ignis', creditTrophy('sighmonk_playtest_red'))
EntityEvents.death('cataclysm:maledictus', creditTrophy('sighmonk_playtest_green'))
EntityEvents.death('cataclysm:scylla', creditTrophy('sighmonk_playtest_blue'))
EntityEvents.death('cataclysm:ender_guardian', creditTrophy('sighmonk_playtest_purple'))

// The Fiw boss only exists so the ritual command succeeds. It is swapped for the
// real dragon two ticks later, after the mod finished closing the portal.
EntityEvents.spawned('fiw_bosses:boss', event => {
  const boss = event.entity
  if (!boss || dimensionOf(boss) !== 'minecraft:the_end') return
  if (bossIdOf(boss) !== SHIM_ID) return

  const server = boss.server
  if (!server) return

  const tier = currentTier(server)
  const { x, y, z } = boss
  const portal = capturePortal(boss.level)
  if (portal) server.persistentData.putString(PORTAL_KEY, portal)
  portalGuardDelay = 40
  portalCheckDelay = 0

  boss.addTag(SHIM_TAG)

  server.scheduleInTicks(2, () => {
    if (!boss.isAlive()) return
    boss.discard()

    server.runCommandSilent(`scoreboard players set DragonHealth EDFR.config ${hpFor(tier)}`)
    server.runCommandSilent(`scoreboard players set MadThreshold EDFR.config ${Math.floor(hpFor(tier) / 2)}`)
    server.runCommandSilent(
      `execute in minecraft:the_end run summon minecraft:ender_dragon ${x} ${y} ${z} ` +
      `{PersistenceRequired:1b,Tags:["${DRAGON_TAG}","${TIER_PREFIX}${tier}"],CustomName:'{"text":"Ender Dragon [Tier ${tier}]","color":"light_purple"}'}`
    )
    showDragonBar(server, tier)

    // EDF's dragon_init resets health and the attribute list on its first tick, so
    // the tier setup has to land after that; the tick loop also retries until EDF
    // tags the dragon engaged, which covers a restart before this callback runs.
    server.scheduleInTicks(10, () => {
      const dragon = findTaggedDragon(server)
      if (!dragon) return
      const tags = dragon.getTags()
      if (tags.contains('ticked') && !tags.contains('engaged')) applyTierSetup(server, tier)
    })
  })
})

EntityEvents.death('minecraft:ender_dragon', event => {
  const dragon = event.entity
  if (!dragon || dimensionOf(dragon) !== 'minecraft:the_end') return
  if (!dragon.getTags().contains(DRAGON_TAG)) return

  const server = dragon.server
  if (!server) return

  reopenPortal(server)
  hideDragonBar(server)
  server.runCommandSilent('execute in minecraft:the_end run kill @e[tag=sighmonk_dragon_minion]')

  const next = Math.min(currentTier(server) + 1, MAX_TIER)
  server.persistentData.putInt(TRIAL_TIER_KEY, next)
  server.runCommandSilent('scoreboard players set DragonHealth EDFR.config 500')
  server.runCommandSilent('scoreboard players set MadThreshold EDFR.config 250')

  const { x, y, z } = dragon
  server.runCommandSilent(
    `execute in minecraft:the_end positioned ${x} ${y} ${z} as @a[distance=..64] run heracles dummy sighmonk_final_dragon`
  )

  const message = Text.gold(`The dragon falls. The next ritual will bring tier ${next}.`)
  dragon.level.players.forEach(player => player.tell(message))
})

// A real dragon has no attack damage attribute, so its direct contact damage is
// multiplied here instead. EDF's scripted attacks and the breath cloud are fixed.
EntityEvents.beforeHurt(event => {
  const source = event.source
  if (!source || !source.entity) return
  const tier = tierOf(source.entity)
  if (tier <= 0) return
  event.damage = event.damage * damageFactor(tier)
})

// Death, despawn, /kill and reset all end with no tagged dragon; the guard then
// restores the captured portal blocks. A restart with the dragon still alive keeps
// it closed because the entity, the tag and the stored blocks all persist. Never
// reopen or hide the bar on world unload, or a relog loses the active fight.
let barCheckDelay = 0
let barAttached = false
let portalRecoveryChecked = false

ServerEvents.tick(event => {
  const server = event.server
  guardPortal(server)

  if (barCheckDelay > 0) {
    barCheckDelay--
    return
  }
  barCheckDelay = 20

  const dragon = findTaggedDragon(server)
  const hasBarKey = !!server.persistentData.getString(BOSS_BAR_KEY)
  if (!dragon) {
    portalRecoveryChecked = false
    if (hasBarKey) hideDragonBar(server)
    return
  }

  if (!hasBarKey || !barAttached) showDragonBar(server, currentTier(server))
  updateDragonBar(server)

  if (!portalRecoveryChecked && !server.persistentData.getString(PORTAL_KEY)) {
    portalRecoveryChecked = true
    const portal = capturePortal(dragon.level)
    if (portal) {
      server.persistentData.putString(PORTAL_KEY, portal)
      closePortal(server)
    }
  }

  const tags = dragon.getTags()
  if (tags.contains('ticked') && !tags.contains('engaged')) {
    applyTierSetup(server, currentTier(server))
  }
})

// Vanilla end crystals are the ordinary respawn path; the playtest uses the
// four-colour ritual instead. EDF summons its own crystals, so only the item use
// is blocked. Placement targets a block, so BlockEvents is the one that matters;
// ItemEvents covers a click that resolves to item use.
// KubeJS event.cancel() throws EventExit and stops the handler immediately, so the
// hint has to be sent before the cancel, not after it.
function refuseEndCrystal(event) {
  const player = event.player
  if (!player || dimensionOf(player) !== 'minecraft:the_end') return
  player.tell(Text.red('The End crystals do not answer here. Use the four Dragon Crystals.'))
  event.cancel()
}

BlockEvents.rightClicked(event => {
  if (event.item.id === 'minecraft:end_crystal') refuseEndCrystal(event)
})

ItemEvents.rightClicked('minecraft:end_crystal', event => {
  refuseEndCrystal(event)
})
