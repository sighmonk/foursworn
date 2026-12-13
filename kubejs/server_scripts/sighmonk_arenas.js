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

// The playtest build disables the WIP apocalypse bosses and the reborn dragon, so
// the repeatable Reborn bounty no longer pays dragon tokens. These operator-only
// helpers keep every skill tree and the End reachable while that content is out.
const PLAYTEST_EYES = [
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
      .then(
        Commands.literal('playtest')
          .requires(source => source.hasPermission(2))
          .then(
            Commands.literal('tokens').executes(ctx => {
              const source = ctx.source
              if (!source.player) return 0

              const commands = source.server.getCommands()
              commands.performPrefixedCommand(source, 'give @s sighmonk_tokens:skill_token 180')
              commands.performPrefixedCommand(source, 'give @s sighmonk_tokens:dragon_token 8')
              source.player.tell(Text.gold('Playtest kit: 180 skill tokens and 8 dragon tokens.'))
              return 1
            })
          )
          .then(
            Commands.literal('eyes').executes(ctx => {
              const source = ctx.source
              if (!source.player) return 0

              const commands = source.server.getCommands()
              PLAYTEST_EYES.forEach(id => commands.performPrefixedCommand(source, `give @s ${id}`))
              source.player.tell(Text.gold('Playtest kit: one of every End Remastered eye.'))
              return 1
            })
          )
          .then(
            Commands.literal('reset-dragon').executes(ctx => {
              const source = ctx.source
              const server = source.server
              server.persistentData.putInt('sighmonk_playtest_tier', 1)
              server.runCommandSilent('scoreboard players set DragonHealth EDFR.config 500')
              server.runCommandSilent('scoreboard players set MadThreshold EDFR.config 250')
              if (source.player) source.player.tell(Text.gold('Playtest dragon tier reset to 1.'))
              return 1
            })
          )
      )
  )
})
