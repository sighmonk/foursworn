ServerEvents.recipes(event => {
  event.shaped('sighmonk:skill_reset', [
    'ENE',
    'NSN',
    'ENE'
  ], {
    E: 'minecraft:echo_shard',
    N: 'minecraft:netherite_ingot',
    S: 'minecraft:nether_star'
  })
})
