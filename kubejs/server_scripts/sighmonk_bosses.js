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

// The first dragon stays on EDF. Every later respawn is replaced by the custom
// final boss, because EDF only owns vanilla ender_dragon entities.
EntityEvents.spawned('minecraft:ender_dragon', event => {
  const server = event.entity.server
  if (!server) return
  if (!server.persistentData.getBoolean(FIRST_DRAGON_FLAG)) return
  if (event.entity.level.dimension().location().toString() !== 'minecraft:the_end') return
  if (event.entity.persistentData.getBoolean('sighmonk_reborn_spawned')) return

  event.entity.persistentData.putBoolean('sighmonk_reborn_spawned', true)

  const x = Math.floor(event.entity.x)
  // The central island surface is around y=65; spawning lower drops the boss
  // into the void when the vanilla dragon dies above the portal.
  const y = Math.max(Math.floor(event.entity.y), 80)
  const z = Math.floor(event.entity.z)

  console.info(`[sighmonk] replacing dragon with ${REBORN_BOSS_ID} at ${x} ${y} ${z}`)
  event.entity.discard()
  server.runCommandSilent(`boss spawn ${REBORN_BOSS_ID} ${x} ${y} ${z}`)
})
