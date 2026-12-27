#click check
execute if score @s jbt_click_check matches 1.. at @s run function jbt:click_check
execute if score @s jbt_click_mob_bag matches 1.. at @s run function jbt:click_check
execute if score @s jbt_click_iron_trowel matches 1.. at @s run function jbt:click_check
execute if score @s jbt_click_diamond_trowel matches 1.. at @s run function jbt:click_check
execute if score @s jbt_click_iron_chisel matches 1.. at @s run function jbt:click_check
execute if score @s jbt_click_diamond_chisel matches 1.. at @s run function jbt:click_check
execute if score @s jbt_click_grass_starter matches 1.. at @s run function jbt:click_check
execute if score @s jbt_click_void_bucket matches 1.. at @s run function jbt:click_check
execute if score @s jbt_click_experience_flask matches 1.. at @s run function jbt:click_check
execute if score @s jbt_click_tape_measure matches 1.. at @s run function jbt:click_check
execute if score @s jbt_click_wrench matches 1.. at @s run function jbt:click_check

#hammer check
execute if score @s jbt_hammer_check matches 1.. at @s run function jbt:hammer/check
execute if score @s jbt_hammer_check_new matches 1.. at @s run function jbt:hammer/check

#magnet check
execute if entity @s[predicate=jbt:magnet] at @s run function jbt:magnet/effect

#ladder check
execute if score @s jbt_ladder_placed matches 1.. at @s run function jbt:ladder/check
execute if score @s jbt_ladder_placed_new matches 1.. at @s run function jbt:ladder/check

#bundle check
execute at @s run function jbt:bundle/check