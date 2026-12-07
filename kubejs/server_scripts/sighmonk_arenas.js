// Player-facing boss structure locator. The datapack function is kept for
// operators, but function output goes to the server source, not the player.
const BOSS_STRUCTURES = [
  ['minecraft:overworld', 'mowziesmobs:wrought_chamber'],
  ['minecraft:overworld', 'bosses_of_mass_destruction:lich_tower'],
  ['minecraft:overworld', 'irons_spellbooks:catacombs'],
  ['minecraft:overworld', 'mowziesmobs:umvuthana_grove'],
  ['minecraft:overworld', 'mowziesmobs:frostmaw_spawn'],
  ['minecraft:overworld', 'mowziesmobs:monastery'],
  ['minecraft:overworld', 'illagerinvasion:illager_fort'],
  ['minecraft:the_nether', 'cataclysm:burning_arena'],
  ['minecraft:the_nether', 'cataclysm:soul_black_smith'],
  ['minecraft:overworld', 'sighmonk:wither_mausoleum'],
  ['minecraft:overworld', 'cataclysm:ancient_factory'],
  ['minecraft:overworld', 'cataclysm:cursed_pyramid'],
  ['minecraft:overworld', 'alexscaves:volcano'],
  ['minecraft:overworld', 'cataclysm:frosted_prison'],
  ['minecraft:overworld', 'cataclysm:acropolis'],
  ['minecraft:overworld', 'cataclysm:sunken_city']
]

ServerEvents.commandRegistry(event => {
  const { commands: Commands } = event

  event.register(
    Commands.literal('sighmonk')
      .then(
        Commands.literal('locate').executes(ctx => {
          const source = ctx.source
          if (!source.player) return 0

          // Run as the player but with operator permission, so locate can read
          // the structure registry without requiring the player to be an op.
          const commandSource = source.withPermission(4)
          BOSS_STRUCTURES.forEach(([dimension, id]) => {
            source.server.getCommands().performPrefixedCommand(
              commandSource,
              `execute in ${dimension} run locate structure ${id}`
            )
          })
          return 1
        })
      )
  )
})
