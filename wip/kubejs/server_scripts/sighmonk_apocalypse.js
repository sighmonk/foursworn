// Economy of the reborn ritual. Any End Remastered eye trades for a sigil, and
// a core from the matching apocalypse boss crafts the Dragon Crystal of that
// colour. The vanilla end crystal keeps its recipe: four of them respawn the
// normal Ender Dragon, while the Dragon Crystals summon the reborn boss.
const COLORS = ['red', 'green', 'blue', 'purple']

const SIGIL_MATERIAL = {
  red: 'minecraft:redstone_block',
  green: 'minecraft:emerald_block',
  blue: 'minecraft:lapis_block',
  purple: 'minecraft:amethyst_block'
}

const APOCALYPSE_SUMMON_TROPHY = {
  red: 'cataclysm:ignitium_ingot',
  green: 'cataclysm:cursium_ingot',
  blue: 'cataclysm:essence_of_the_storm',
  purple: 'cataclysm:gauntlet_of_guard'
}

ServerEvents.tags('item', event => {
  event.add('sighmonk:end_eyes', [
    'endrem:black_eye',
    'endrem:cold_eye',
    'endrem:corrupted_eye',
    'endrem:cryptic_eye',
    'endrem:cursed_eye',
    'endrem:evil_eye',
    'endrem:exotic_eye',
    'endrem:guardian_eye',
    'endrem:lost_eye',
    'endrem:magical_eye',
    'endrem:nether_eye',
    'endrem:old_eye',
    'endrem:rogue_eye',
    'endrem:undead_eye',
    'endrem:witch_eye',
    'endrem:wither_eye'
  ])
})

ServerEvents.recipes(event => {
  COLORS.forEach(color => {
    event.shapeless(`kubejs:apocalypse_sigil_${color}`, [
      '#sighmonk:end_eyes',
      SIGIL_MATERIAL[color]
    ]).id(`sighmonk:apocalypse_sigil_${color}`)

    event.shaped(`sighmonk_bosses:dragon_crystal_${color}`, [
      'GGG',
      'GCG',
      'GEG'
    ], {
      G: 'minecraft:glass',
      C: `kubejs:apocalypse_core_${color}`,
      E: 'minecraft:ender_eye'
    }).id(`sighmonk:dragon_crystal_${color}`)

    event.shaped(`sighmonk:summon_apocalypse_${color}`, [
      'NTN',
      'TET',
      'NTN'
    ], {
      N: 'minecraft:netherite_ingot',
      T: APOCALYPSE_SUMMON_TROPHY[color],
      E: 'minecraft:ender_eye'
    }).id(`sighmonk:summon_apocalypse_${color}`)
  })
})
