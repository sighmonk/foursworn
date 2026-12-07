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

// Trophies the reborn ritual consumes. Each one is a guaranteed drop from a
// different boss, so the second dragon needs real progression, not four crystals.
const RITUAL_ITEMS = [
  ['minecraft:nether_star', 'Nether Star from the Wither'],
  ['cataclysm:monstrous_horn', 'Monstrous Horn from the Netherite Monstrosity'],
  ['bosses_of_mass_destruction:ancient_anima', 'Ancient Anima from the Night Lich'],
  ['mowziesmobs:wrought_helmet', 'Wrought Helmet from the Ferrous Wroughtnaut']
]

function consumeOne(player, id) {
  const inventory = player.inventory
  for (let slot = 0; slot < inventory.slots; slot++) {
    const stack = inventory.getStackInSlot(slot)
    if (stack && !stack.empty && stack.id === id) {
      stack.shrink(1)
      inventory.setChanged()
      return true
    }
  }
  return false
}

EntityEvents.death('minecraft:ender_dragon', event => {
  const server = event.entity.server
  if (!server) return
  if (event.entity.level.dimension().location().toString() !== 'minecraft:the_end') return
  server.persistentData.putBoolean(FIRST_DRAGON_FLAG, true)
})

// A world that killed the dragon before this script existed still has the
// advancement, so the flag can be rebuilt from it.
PlayerEvents.advancement('minecraft:end/kill_dragon', event => {
  const server = event.player.server
  if (server) server.persistentData.putBoolean(FIRST_DRAGON_FLAG, true)
})

const END_DIMENSION = 'minecraft:the_end'

// Better End Island only accepts four crystals at its own spots (7 blocks out
// at portalY+1) or at the vanilla fallback (2 blocks out at portalY-2). A normal
// ring on the portal frame matches neither, so the ritual watches every crystal
// placed near the exit portal instead.
function nearbyCrystals(level) {
  const crystals = []
  level.getEntitiesWithin(AABB.of(-16, 32, -16, 16, 96, 16)).forEach(entity => {
    if (`${entity.type}` === 'minecraft:end_crystal') crystals.push(entity)
  })
  return crystals
}

function rebornAlive(level) {
  let alive = false
  level.getEntitiesWithin(AABB.of(-1000, -1000, -1000, 1000, 1000, 1000)).forEach(entity => {
    if (`${entity.type}` === 'fiw_bosses:boss') alive = true
  })
  return alive
}

function tell(player, text) {
  try {
    player.tell(Text.of(text))
  } catch (err) {
    console.warn(`[sighmonk] could not message ${player.username}: ${err}`)
  }
}

// Returns true when the boss was spawned (or the inventory could not be read and
// the fight was allowed anyway), false when a trophy is missing.
function attemptRitual(server, player, x, y, z) {
  let missing
  try {
    missing = RITUAL_ITEMS.filter(([id]) => player.inventory.count(id) < 1)
  } catch (err) {
    // Never let a broken inventory read block the fight.
    console.warn(`[sighmonk] ritual check failed, spawning anyway: ${err}`)
    server.runCommandSilent(`boss spawn ${REBORN_BOSS_ID} ${x} ${y} ${z}`)
    return true
  }

  if (missing.length > 0) {
    missing.forEach(([id, label]) => tell(player, `The ritual still needs: ${label}`))
    console.info(`[sighmonk] ritual refused for ${player.username}: missing ${missing.map(m => m[0]).join(', ')}`)
    return false
  }

  RITUAL_ITEMS.forEach(([id]) => consumeOne(player, id))
  console.info(`[sighmonk] spawning ${REBORN_BOSS_ID} at ${x} ${y} ${z} for ${player.username}`)
  server.runCommandSilent(`boss spawn ${REBORN_BOSS_ID} ${x} ${y} ${z}`)
  return true
}

// The first dragon stays on EDF. Every later respawn is replaced by the custom
// final boss, but only when the player at the ritual has all four trophies.
EntityEvents.spawned('minecraft:ender_dragon', event => {
  const server = event.entity.server
  if (!server) return
  if (!server.persistentData.getBoolean(FIRST_DRAGON_FLAG)) return
  if (event.entity.level.dimension().location().toString() !== END_DIMENSION) return
  if (event.entity.persistentData.getBoolean('sighmonk_reborn_spawned')) return

  event.entity.persistentData.putBoolean('sighmonk_reborn_spawned', true)

  const x = Math.floor(event.entity.x)
  // The central island surface is around y=65; spawning lower drops the boss
  // into the void when the vanilla dragon dies above the portal.
  const y = Math.max(Math.floor(event.entity.y), 80)
  const z = Math.floor(event.entity.z)

  const level = event.entity.level
  const player = level.getNearestPlayer(x, y, z, 80, false)
  event.entity.discard()

  if (rebornAlive(level)) return
  if (!player) {
    console.info('[sighmonk] dragon respawn with no player nearby; ritual skipped')
    return
  }

  attemptRitual(server, player, x, y, z)
})

// Crystals placed around the exit portal are the player-facing ritual. Counting
// them here also gives the chat feedback Better End Island never sends.
EntityEvents.spawned('minecraft:end_crystal', event => {
  const level = event.entity.level
  const server = level.server
  if (!server) return
  if (level.dimension().location().toString() !== END_DIMENSION) return
  if (!server.persistentData.getBoolean(FIRST_DRAGON_FLAG)) return

  // The crystal is not in the level yet while the event fires.
  server.scheduleInTicks(1, () => {
    if (rebornAlive(level)) return

    const crystals = nearbyCrystals(level)
    const player = level.getNearestPlayer(0, 64, 0, 80, false)
    if (!player) return

    if (crystals.length < 4) {
      tell(player, `The ritual needs four end crystals around the exit portal (${crystals.length}/4).`)
      return
    }

    if (attemptRitual(server, player, 0, 80, 0)) {
      crystals.forEach(crystal => crystal.discard())
    }
  })
})
