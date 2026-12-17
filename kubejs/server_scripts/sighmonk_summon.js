// Right-click summoning for the Eye Hunt bosses. The Wither is not here: it is
// still built on the Wither Mausoleum skull altar.
const SIGHMONK_SUMMON_TARGETS = {
  'sighmonk:summon_wroughtnaut': { entity: 'mowziesmobs:ferrous_wroughtnaut', boss: 'Ferrous Wroughtnaut' },
  'sighmonk:summon_night_lich': { entity: 'bosses_of_mass_destruction:lich', boss: 'Night Lich' },
  'sighmonk:summon_dead_king': { entity: 'irons_spellbooks:dead_king', boss: 'The Dead King' },
  'sighmonk:summon_umvuthi': { entity: 'mowziesmobs:umvuthi', boss: 'Umvuthi, the Sunbird' },
  'sighmonk:summon_frostmaw': { entity: 'mowziesmobs:frostmaw', boss: 'Frostmaw' },
  'sighmonk:summon_sculptor': { entity: 'mowziesmobs:sculptor', boss: 'Tongbi, the Sculptor' },
  'sighmonk:summon_invoker': { entity: 'illagerinvasion:invoker', boss: 'Invoker' },
  'sighmonk:summon_netherite_monstrosity': { entity: 'cataclysm:netherite_monstrosity', boss: 'Netherite Monstrosity' },
  'sighmonk:summon_ignis': { entity: 'cataclysm:ignis', boss: 'Ignis' },
  'sighmonk:summon_harbinger': { entity: 'cataclysm:the_harbinger', boss: 'The Harbinger' },
  'sighmonk:summon_ancient_remnant': { entity: 'cataclysm:ancient_remnant', boss: 'Ancient Remnant' },
  'sighmonk:summon_luxtructosaurus': { entity: 'alexscaves:luxtructosaurus', boss: 'Luxtructosaurus' },
  'sighmonk:summon_maledictus': { entity: 'cataclysm:maledictus', boss: 'Maledictus' },
  'sighmonk:summon_scylla': { entity: 'cataclysm:scylla', boss: 'Scylla' },
  'sighmonk:summon_leviathan': { entity: 'cataclysm:the_leviathan', boss: 'The Leviathan' }
}

const SIGHMONK_SUMMON_RADIUS = 128

function sighmonkSummonDimension(player) {
  const dimension = player.level.dimension
  return dimension && dimension.location ? `${dimension.location()}` : `${dimension}`
}

function sighmonkSummonAlreadyAlive(player, entityId) {
  const { x, y, z } = player
  const radius = SIGHMONK_SUMMON_RADIUS
  const nearby = player.level.getEntitiesWithin(AABB.of(x - radius, y - radius, z - radius, x + radius, y + radius, z + radius))
  let alive = false
  nearby.forEach(entity => {
    if (`${entity.type}` === entityId) alive = true
  })
  return alive
}

function sighmonkSummonBoss(itemId, event) {
  const player = event.player
  if (!player || !player.isServerPlayer()) return

  const target = SIGHMONK_SUMMON_TARGETS[itemId]
  if (!target) return

  event.cancel()
  if (sighmonkSummonAlreadyAlive(player, target.entity)) {
    player.tell(Text.red(`${target.boss} is already nearby.`))
    return
  }

  const { x, y, z } = player
  const dimension = sighmonkSummonDimension(player)
  player.server.runCommandSilent(
    `execute in ${dimension} run summon ${target.entity} ${x} ${y} ${z}`
  )
  event.item.shrink(1)
  player.tell(Text.gold(`${target.boss} answers your call.`))
  player.server.runCommandSilent(
    `execute as ${player.username} at @s run playsound minecraft:block.beacon.activate master @s ~ ~ ~ 0.7 1.2`
  )
}

Object.keys(SIGHMONK_SUMMON_TARGETS).forEach(itemId => {
  ItemEvents.rightClicked(itemId, event => sighmonkSummonBoss(itemId, event))
})
