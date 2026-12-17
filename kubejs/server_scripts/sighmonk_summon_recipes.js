// Demanding recipes for the Eye Hunt summon items. Every recipe puts the Eye of
// Ender in the centre and wraps it in rare, boss-themed materials.
const SIGHMONK_SUMMON_RECIPES = [
  {
    slug: 'wroughtnaut',
    pattern: ['NIN', 'IEI', 'NIN'],
    key: { N: 'minecraft:netherite_ingot', I: 'minecraft:iron_block', E: 'minecraft:ender_eye' }
  },
  {
    slug: 'night_lich',
    pattern: ['BWB', 'SES', 'BWB'],
    key: {
      B: 'minecraft:bone_block',
      W: 'minecraft:wither_skeleton_skull',
      S: 'minecraft:soul_lantern',
      E: 'minecraft:ender_eye'
    }
  },
  {
    slug: 'dead_king',
    pattern: ['GAG', 'AEA', 'GAG'],
    key: { G: 'minecraft:gold_block', A: 'minecraft:amethyst_shard', E: 'minecraft:ender_eye' }
  },
  {
    slug: 'umvuthi',
    pattern: ['GBG', 'BEB', 'GBG'],
    key: { G: 'minecraft:gold_block', B: 'minecraft:blaze_rod', E: 'minecraft:ender_eye' }
  },
  {
    slug: 'frostmaw',
    pattern: ['NBN', 'BEB', 'NBN'],
    key: { N: 'minecraft:netherite_ingot', B: 'minecraft:blue_ice', E: 'minecraft:ender_eye' }
  },
  {
    slug: 'sculptor',
    pattern: ['DAD', 'AEA', 'DAD'],
    key: { D: 'minecraft:diamond_block', A: 'minecraft:amethyst_shard', E: 'minecraft:ender_eye' }
  },
  {
    slug: 'invoker',
    pattern: ['GLG', 'LEL', 'GLG'],
    key: { G: 'minecraft:emerald_block', L: 'minecraft:lapis_block', E: 'minecraft:ender_eye' }
  },
  {
    slug: 'netherite_monstrosity',
    pattern: ['NDN', 'DED', 'NDN'],
    key: { N: 'minecraft:netherite_ingot', D: 'minecraft:ancient_debris', E: 'minecraft:ender_eye' }
  },
  {
    slug: 'ignis',
    pattern: ['MBM', 'BEB', 'MBM'],
    key: { M: 'minecraft:magma_cream', B: 'minecraft:blaze_rod', E: 'minecraft:ender_eye' }
  },
  {
    slug: 'harbinger',
    pattern: ['NON', 'SES', 'NON'],
    key: {
      N: 'minecraft:netherite_ingot',
      O: 'minecraft:crying_obsidian',
      S: 'minecraft:nether_star',
      E: 'minecraft:ender_eye'
    }
  },
  {
    slug: 'ancient_remnant',
    pattern: ['GDG', 'DED', 'GDG'],
    key: { G: 'minecraft:gold_block', D: 'minecraft:diamond_block', E: 'minecraft:ender_eye' }
  },
  {
    slug: 'luxtructosaurus',
    pattern: ['FIF', 'IEI', 'FIF'],
    key: { F: 'minecraft:fire_charge', I: 'cataclysm:ignitium_ingot', E: 'minecraft:ender_eye' }
  },
  {
    slug: 'maledictus',
    pattern: ['NPN', 'PEP', 'NPN'],
    key: { N: 'minecraft:netherite_ingot', P: 'minecraft:packed_ice', E: 'minecraft:ender_eye' }
  },
  {
    slug: 'scylla',
    pattern: ['NPN', 'PEP', 'NPN'],
    key: { N: 'minecraft:netherite_ingot', P: 'minecraft:prismarine_bricks', E: 'minecraft:ender_eye' }
  },
  {
    slug: 'leviathan',
    pattern: ['NPN', 'PEP', 'NPN'],
    key: { N: 'minecraft:netherite_ingot', P: 'minecraft:prismarine_shard', E: 'minecraft:ender_eye' }
  }
]

ServerEvents.recipes(event => {
  SIGHMONK_SUMMON_RECIPES.forEach(recipe => {
    event.shaped(`sighmonk:summon_${recipe.slug}`, recipe.pattern, recipe.key)
      .id(`sighmonk:summon_${recipe.slug}`)
  })
})
