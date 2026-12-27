scoreboard players set @s jbt_ladder_placed 0
scoreboard players set @s jbt_ladder_placed_new 0
execute if entity @s[predicate=jbt:ladder] at @s anchored eyes positioned ^ ^ ^ anchored feet run function jbt:ladder/ray/start