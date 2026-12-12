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
  const dimension = String(event.entity.level.dimension)
  server.runCommandSilent(
    `execute in ${dimension} run summon item ${x} ${y} ${z} {Item:{id:"${eye}",count:1},PickupDelay:0s,Invulnerable:1b,Age:-32768s}`
  )
})

const FIRST_DRAGON_FLAG = 'sighmonk_first_dragon_defeated'
const END_DIMENSION = 'minecraft:the_end'

// The island ships four invulnerable summoning crystals, and an aborted respawn
// can leave more behind. They are cleared after every dragon death so the next
// vanilla respawn starts from a clean arena and cannot be triggered by leftovers.
// The sweep waits a couple of ticks on purpose: removing an entity while it is
// still being added leaves it in the level's entity list (Better End Island still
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
})

// A world that killed the dragon before this script existed still has the
// advancement, so the flag can be rebuilt from it.
PlayerEvents.advancement('minecraft:end/kill_dragon', event => {
  const server = event.player.server
  if (server) server.persistentData.putBoolean(FIRST_DRAGON_FLAG, true)
})

// Vanilla end crystals stay available after the first dragon. Better End Island
// turns the four placed on its tower anchors into a normal Ender Dragon, which is
// a separate fight from the four-crystal reborn ritual above.
