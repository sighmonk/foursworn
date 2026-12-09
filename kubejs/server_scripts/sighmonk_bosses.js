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
const FIRST_DRAGON_POINTS = 'sighmonk_first_dragon_points'
const REBORN_BOSS_ID = 'sighmonk_ender_dragon_reborn'
const REBORN_KILLS = 'sighmonk_reborn_kills'
const REBORN_TIERS = 12
const END_DIMENSION = 'minecraft:the_end'

// The crystals are anchors: in the End they only hold on bedrock or obsidian,
// which the island and the post-kill pillars already provide in abundance.
const SUPPORT_BLOCKS = ['minecraft:bedrock', 'minecraft:obsidian']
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

function validSupport(level, x, y, z) {
  return SUPPORT_BLOCKS.indexOf(blockId(level.getBlock(x, y - 1, z))) !== -1
}

function positionKey(color) {
  return `sighmonk_crystal_${color}`
}

// A colour can be placed more than once; every copy is tracked so a stray
// crystal still counts instead of leaving the player with a silent dead block.
function parsePositions(raw) {
  const out = []
  if (!raw) return out
  raw.split(';').forEach(part => {
    if (!part) return
    const p = part.split(',')
    if (p.length !== 3) return
    out.push({ x: parseInt(p[0]), y: parseInt(p[1]), z: parseInt(p[2]) })
  })
  return out
}

function formatPositions(list) {
  return list.map(p => `${p.x},${p.y},${p.z}`).join(';')
}

function writePositions(server, color, list) {
  server.persistentData.putString(positionKey(color), formatPositions(list.slice(-8)))
}

function savePosition(server, color, block) {
  const x = block.getX()
  const y = block.getY()
  const z = block.getZ()
  const list = parsePositions(`${server.persistentData.getString(positionKey(color))}`)
    .filter(p => p.x !== x || p.y !== y || p.z !== z)
  list.push({ x: x, y: y, z: z })
  writePositions(server, color, list)
}

function forgetPosition(server, color, x, y, z) {
  const list = parsePositions(`${server.persistentData.getString(positionKey(color))}`)
    .filter(p => p.x !== x || p.y !== y || p.z !== z)
  writePositions(server, color, list)
}

// Recorded positions -> live blocks. Dead entries are pruned so the count stays
// honest after a break, an explosion or a displaced support.
function liveCrystals(server, level, color) {
  const list = parsePositions(`${server.persistentData.getString(positionKey(color))}`)
  const live = []
  const kept = []
  list.forEach(p => {
    const block = level.getBlock(p.x, p.y, p.z)
    if (blockId(block) !== `${CRYSTAL_PREFIX}${color}`) return
    live.push(block)
    kept.push(p)
  })
  if (kept.length !== list.length) writePositions(server, color, kept)
  return live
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

// The boss id lives in the boss entity's own NBT (`BossId`). Depending on how
// the tag is wrapped, the read is either the map property or the CompoundTag
// getter; try both so a wrapper change cannot disable the tier counter.
function bossIdOf(entity) {
  let nbt
  try {
    nbt = entity.nbt
  } catch (err) {
    nbt = null
  }
  if (!nbt) return ''

  try {
    if (typeof nbt.getString === 'function') {
      const fromGetter = nbt.getString('BossId')
      if (fromGetter) return `${fromGetter}`
    }
  } catch (err) {
    // fall through to the property read
  }

  try {
    const direct = nbt.BossId
    return direct ? `${direct}` : ''
  } catch (err) {
    return ''
  }
}

function isReborn(entity) {
  const id = bossIdOf(entity)
  if (id) return id === REBORN_BOSS_ID
  return `${entity.customName}`.toLowerCase().includes('ender dragon reborn')
}

function nextRebornTier(server) {
  const kills = server.persistentData.getInt(REBORN_KILLS) || 0
  return Math.min(kills + 1, REBORN_TIERS)
}

// The island ships four invulnerable summoning crystals, and a leftover respawn
// can leave more behind. Four of them are all Better End Island needs to start
// the vanilla fight again, so the arena is swept after every dragon death. The
// sweep waits a couple of ticks on purpose: removing an entity while it is still
// being added leaves it in the level's entity list (Better End Island still
// counts it) and spawns a ghost on the client.
function clearArenaCrystals(level) {
  const crystals = []
  level.getEntitiesWithin(AABB.of(-96, 0, -96, 96, 256, 96)).forEach(entity => {
    if (`${entity.type}` === 'minecraft:end_crystal') crystals.push(entity)
  })
  crystals.forEach(crystal => crystal.discard())
  if (crystals.length > 0) {
    console.info(`[sighmonk] removed ${crystals.length} end crystals from the arena`)
  }
}

function tryRitual(server, level, player) {
  const crystals = {}
  CRYSTAL_COLORS.forEach(color => {
    const live = liveCrystals(server, level, color)
    if (live.length > 0) crystals[color] = live
  })

  const missing = CRYSTAL_COLORS.filter(color => !crystals[color])
  if (missing.length > 0) {
    tell(player, `The ritual has ${4 - missing.length}/4 dragon crystals: missing ${missing.join(', ')}.`)
    return false
  }

  if (rebornAlive(level)) {
    tell(player, 'The Ender Dragon Reborn is already awake.')
    return false
  }

  const y = Math.max((portalY(level) || 70) + 10, 80)
  CRYSTAL_COLORS.forEach(color => {
    crystals[color].forEach(block => clearBlock(server, block))
    writePositions(server, color, [])
  })
  const tier = nextRebornTier(server)
  const variant = tier > 1 ? ` variant tier_${tier}` : ''
  console.info(`[sighmonk] spawning ${REBORN_BOSS_ID} at 0 ${y} 0 (tier ${tier}) for ${player.username}`)
  server.runCommandSilent(`boss spawn ${REBORN_BOSS_ID}${variant} 0 ${y} 0`)
  tell(player, 'The four crystals shatter and the dragon answers wrong.')
  return true
}

CRYSTAL_COLORS.forEach(color => {
  BlockEvents.placed(`${CRYSTAL_PREFIX}${color}`, event => {
    const level = event.level
    const server = level.server
    if (!server) return
    if (String(level.dimension) !== END_DIMENSION) return

    const player = event.entity
    const placed = event.block
    const x = placed.getX()
    const y = placed.getY()
    const z = placed.getZ()

    // The block is not in the level yet while the event fires.
    server.scheduleInTicks(1, () => {
      if (!validSupport(level, x, y, z)) {
        clearBlock(server, placed)
        refund(server, x + 0.5, y + 0.5, z + 0.5, `${CRYSTAL_PREFIX}${color}`)
        if (player) tell(player, 'A dragon crystal only holds on bedrock or obsidian.')
        return
      }

      savePosition(server, color, placed)
      if (!firstDragonDefeated(server)) return
      if (!player) return
      tryRitual(server, level, player)
    })
  })

  BlockEvents.broken(`${CRYSTAL_PREFIX}${color}`, event => {
    const broken = event.block
    const server = broken.getLevel().server
    if (!server) return
    forgetPosition(server, color, broken.getX(), broken.getY(), broken.getZ())
  })
})

EntityEvents.death('minecraft:ender_dragon', event => {
  const server = event.entity.server
  if (!server) return
  if (String(event.entity.level.dimension) !== END_DIMENSION) return
  const data = server.persistentData
  data.putBoolean(FIRST_DRAGON_FLAG, true)

  // The portal, the tower and the four summoning crystals all exist by the time
  // the death is handled, so sweeping a couple of ticks later leaves every entity
  // fully tracked and safe to remove.
  const level = event.entity.level
  server.scheduleInTicks(2, () => clearArenaCrystals(level))

  // Separate from the flag above: the advancement bridge may set that flag
  // first, but this point is paid exactly once per world.
  if (data.getBoolean(FIRST_DRAGON_POINTS)) return
  data.putBoolean(FIRST_DRAGON_POINTS, true)

  // The first dragon pays for the second class. Every nearby player earns the
  // same point so a co-op group keeps the same unlock pace.
  const { x, y, z } = event.entity
  server.runCommandSilent(
    `execute in ${END_DIMENSION} positioned ${x} ${y} ${z} run puffish_skills points add @a[distance=..128] dragon 1 sighmonk:dragon_kill`
  )
  server.runCommandSilent(
    `execute in ${END_DIMENSION} positioned ${x} ${y} ${z} as @a[distance=..128] run function sighmonk:tree_points`
  )
})

// The reborn dragon is repeatable; each kill raises the world tier for the next
// spawn. The points themselves are paid by the boss definition's rewards.
EntityEvents.death('fiw_bosses:boss', event => {
  const server = event.entity.server
  if (!server) return
  if (!isReborn(event.entity)) return

  const kills = (server.persistentData.getInt(REBORN_KILLS) || 0) + 1
  server.persistentData.putInt(REBORN_KILLS, kills)
  console.info(
    `[sighmonk] ${REBORN_BOSS_ID} defeated ${kills} time(s); next spawn tier ${Math.min(kills + 1, REBORN_TIERS)}`
  )

  // Repeatable dragon kills stay useful after every class gate is bought: each
  // nearby player's unlocked class and subclass trees gain a point.
  const { x, y, z } = event.entity
  const dimension = String(event.entity.level.dimension)
  server.runCommandSilent(
    `execute in ${dimension} positioned ${x} ${y} ${z} as @a[distance=..64] run function sighmonk:tree_points`
  )
})

// A world that killed the dragon before this script existed still has the
// advancement, so the flag can be rebuilt from it.
PlayerEvents.advancement('minecraft:end/kill_dragon', event => {
  const server = event.player.server
  if (server) server.persistentData.putBoolean(FIRST_DRAGON_FLAG, true)
})

// Vanilla end crystals are retired after the first dragon: Better End Island
// checks for the four of them on the tick they are placed and would start a
// respawn behind the ritual's back. Refuse the placement before the entity
// exists; deleting it afterwards is always one tick too late.
BlockEvents.rightClicked(event => {
  const player = event.player
  if (!player || !player.isServerPlayer()) return
  if (`${event.item.id}` !== 'minecraft:end_crystal') return
  if (String(player.level.dimension) !== END_DIMENSION) return
  const server = player.server
  if (!server || !firstDragonDefeated(server)) return

  event.cancel()
  tell(player, 'The dragon no longer answers to end crystals. Use the four Dragon Crystals.')
})

// A respawn that was already running when the fix landed can still produce a
// vanilla dragon. Kill it instead of discarding it: the death is what lets the
// dragon fight record `dragonKilled`, so Better End Island stops recreating it,
// and a discard here would leave a ghost on every client.
EntityEvents.spawned('minecraft:ender_dragon', event => {
  const server = event.entity.server
  if (!server) return
  if (!firstDragonDefeated(server)) return
  if (String(event.entity.level.dimension) !== END_DIMENSION) return

  console.info('[sighmonk] killing a stray vanilla dragon in the End; the ritual owns the respawn')
  event.entity.kill()
})
