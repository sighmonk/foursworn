// End Remastered eyes are boss-only. Eye Config strips every default source;
// this map is the single source of truth for the boss -> eye drop.
const EYE_BY_BOSS = {
  'mowziesmobs:ferrous_wroughtnaut': 'endrem:lost_eye',
  'bosses_of_mass_destruction:lich': 'endrem:undead_eye',
  'irons_spellbooks:dead_king': 'endrem:magical_eye',
  'mowziesmobs:umvuthi': 'endrem:evil_eye',
  'mowziesmobs:frostmaw': 'endrem:cold_eye',
  'mowziesmobs:sculptor': 'endrem:cryptic_eye',
  'illagerinvasion:invoker': 'endrem:witch_eye',
  'cataclysm:netherite_monstrosity': 'endrem:cursed_eye',
  'cataclysm:ignis': 'endrem:nether_eye',
  'minecraft:wither': 'endrem:wither_eye',
  'cataclysm:the_harbinger': 'endrem:rogue_eye',
  'cataclysm:ancient_remnant': 'endrem:old_eye',
  'alexscaves:luxtructosaurus': 'endrem:exotic_eye',
  'cataclysm:maledictus': 'endrem:corrupted_eye',
  'cataclysm:scylla': 'endrem:guardian_eye',
  'cataclysm:the_leviathan': 'endrem:black_eye'
}

// The three crafted eyes would let a player skip three bosses.
ServerEvents.recipes(event => {
  ['endrem:exotic_eye', 'endrem:undead_eye', 'endrem:witch_eye'].forEach(id => {
    event.remove({ id: id })
  })
})

// Multiplayer Bosses cancels LivingDropsEvent for bosses in co-op, so the eye
// is spawned as its own item entity instead of being part of the loot event.
EntityEvents.death(event => {
  const server = event.entity.server
  if (!server) return

  const eye = EYE_BY_BOSS[event.entity.type]
  if (!eye) return

  const { x, y, z } = event.entity
  server.runCommandSilent(
    `summon item ${x} ${y} ${z} {Item:{id:"${eye}",count:1},PickupDelay:0s,Invulnerable:1b,Age:-32768s}`
  )
})

const FIRST_DRAGON_FLAG = 'sighmonk_first_dragon_defeated'
const REBORN_BOSS_ID = 'sighmonk_ender_dragon_reborn'
const END_DIMENSION = 'minecraft:the_end'

// Better End Island checks for summoning crystals at portalY+1, seven blocks out
// from the exit portal in each horizontal direction. The Dragon Crystals use the
// same four spots, so the vanilla and the modded ritual never compete for space.
const PEDESTAL_OFFSETS = [[7, 0], [-7, 0], [0, 7], [0, -7]]
const CRYSTAL_PREFIX = 'sighmonk_end:dragon_crystal_'
const CRYSTAL_COLORS = ['red', 'green', 'blue', 'purple']

function tell(player, text) {
  try {
    player.tell(Text.of(text))
  } catch (err) {
    console.warn(`[sighmonk] could not message ${player.username}: ${err}`)
  }
}

function firstDragonDefeated(server) {
  return server.persistentData.getBoolean(FIRST_DRAGON_FLAG)
}

function blockId(block) {
  const state = `${block.toBlockStateString()}`
  const bracket = state.indexOf('[')
  return bracket === -1 ? state : state.substring(0, bracket)
}

// The exit portal block sits on the island surface, usually y=65. Everything the
// ritual does is relative to it, so a rebuilt or moved island still works.
function portalY(level) {
  for (let y = 40; y <= 100; y++) {
    if (blockId(level.getBlock(0, y, 0)) === 'minecraft:end_portal') return y
  }
  return null
}

function pedestals(level) {
  const y = portalY(level)
  if (y === null) return null
  return PEDESTAL_OFFSETS.map(([dx, dz]) => level.getBlock(dx, y + 1, dz))
}

function sameSpot(a, b) {
  return a.getX() === b.getX() && a.getY() === b.getY() && a.getZ() === b.getZ()
}

function crystalColor(block) {
  const id = blockId(block)
  if (!id.startsWith(CRYSTAL_PREFIX)) return null
  return id.substring(CRYSTAL_PREFIX.length)
}

// Colour -> pedestal block for every Dragon Crystal currently on a pedestal.
function crystalsOnPedestals(level) {
  const spots = pedestals(level)
  const found = {}
  if (!spots) return { spots: null, colors: found }
  spots.forEach(spot => {
    const color = crystalColor(spot)
    if (color) found[color] = spot
  })
  return { spots: spots, colors: found }
}

function clearBlock(server, block) {
  server.runCommandSilent(`setblock ${block.getX()} ${block.getY()} ${block.getZ()} air`)
}

function refund(server, x, y, z, item) {
  server.runCommandSilent(
    `summon item ${x} ${y} ${z} {Item:{id:"${item}",count:1},PickupDelay:0s,Invulnerable:1b,Age:-32768s}`
  )
}

function rebornAlive(level) {
  let alive = false
  level.getEntitiesWithin(AABB.of(-1000, -1000, -1000, 1000, 1000, 1000)).forEach(entity => {
    if (`${entity.type}` === 'fiw_bosses:boss') alive = true
  })
  return alive
}

// Any leftover vanilla summoning crystal is refunded and removed. Without this
// Better End Island finds four crystals and respawns the vanilla dragon forever,
// which is what made the old ritual complain about missing items yet still
// summon a dragon.
function clearSummoningCrystals(server, level) {
  const y = portalY(level)
  const centerY = y === null ? 80 : y + 1
  const crystals = []
  level.getEntitiesWithin(AABB.of(-16, centerY - 6, -16, 16, centerY + 10, 16)).forEach(entity => {
    if (`${entity.type}` === 'minecraft:end_crystal') crystals.push(entity)
  })
  crystals.forEach(crystal => {
    refund(server, crystal.x, crystal.y, crystal.z, 'minecraft:end_crystal')
    crystal.discard()
  })
  if (crystals.length > 0) {
    console.info(`[sighmonk] removed ${crystals.length} vanilla summoning crystals`)
  }
}

function tryRitual(server, level, player) {
  const state = crystalsOnPedestals(level)
  if (!state.spots) {
    tell(player, 'The ritual cannot find the exit portal.')
    return false
  }

  const missing = CRYSTAL_COLORS.filter(color => !state.colors[color])
  if (missing.length > 0) {
    tell(player, `The ritual needs four different dragon crystals (${4 - missing.length}/4): missing ${missing.join(', ')}.`)
    return false
  }

  if (rebornAlive(level)) {
    tell(player, 'The Ender Dragon Reborn is already awake.')
    return false
  }

  const y = Math.max((portalY(level) || 70) + 10, 80)
  CRYSTAL_COLORS.forEach(color => clearBlock(server, state.colors[color]))
  console.info(`[sighmonk] spawning ${REBORN_BOSS_ID} at 0 ${y} 0 for ${player.username}`)
  server.runCommandSilent(`boss spawn ${REBORN_BOSS_ID} 0 ${y} 0`)
  tell(player, 'The four crystals shatter and the dragon answers wrong.')
  return true
}

CRYSTAL_COLORS.forEach(color => {
  BlockEvents.placed(`${CRYSTAL_PREFIX}${color}`, event => {
    const level = event.level
    const server = level.server
    if (!server) return
    if (String(level.dimension) !== END_DIMENSION) return
    if (!firstDragonDefeated(server)) return

    const player = event.entity
    const placed = event.block

    // The block is not in the level yet while the event fires.
    server.scheduleInTicks(1, () => {
      const state = crystalsOnPedestals(level)
      if (!state.spots) return

      const onPedestal = state.spots.some(spot => sameSpot(spot, placed))
      if (!onPedestal) {
        clearBlock(server, placed)
        if (player) {
          server.runCommandSilent(`give ${player.username} ${CRYSTAL_PREFIX}${color} 1`)
          tell(player, 'A dragon crystal only holds on the four pedestals around the exit portal.')
        }
        return
      }

      if (!player) return
      tryRitual(server, level, player)
    })
  })
})

EntityEvents.death('minecraft:ender_dragon', event => {
  const server = event.entity.server
  if (!server) return
  if (String(event.entity.level.dimension) !== END_DIMENSION) return
  server.persistentData.putBoolean(FIRST_DRAGON_FLAG, true)
  clearSummoningCrystals(server, event.entity.level)
})

// A world that killed the dragon before this script existed still has the
// advancement, so the flag can be rebuilt from it.
PlayerEvents.advancement('minecraft:end/kill_dragon', event => {
  const server = event.player.server
  if (server) server.persistentData.putBoolean(FIRST_DRAGON_FLAG, true)
})

// Vanilla end crystals are retired after the first dragon: Better End Island
// would use them to respawn the vanilla dragon behind the ritual's back.
EntityEvents.spawned('minecraft:end_crystal', event => {
  const server = event.entity.server
  if (!server) return
  if (!firstDragonDefeated(server)) return
  if (String(event.entity.level.dimension) !== END_DIMENSION) return

  refund(server, event.entity.x, event.entity.y, event.entity.z, 'minecraft:end_crystal')
  event.entity.discard()
})

// The first dragon stays on EDF. Every later vanilla dragon is removed; the
// only way to fight the final boss is the four-crystal ritual.
EntityEvents.spawned('minecraft:ender_dragon', event => {
  const server = event.entity.server
  if (!server) return
  if (!firstDragonDefeated(server)) return

  const level = event.entity.level
  if (String(level.dimension) !== END_DIMENSION) return

  console.info('[sighmonk] discarding a vanilla dragon spawn in the End; the ritual owns the respawn')
  event.entity.discard()
  clearSummoningCrystals(server, level)
})
