# Replaces EDF Remastered's four vanilla End Zombies with modded End minions.
particle smoke ~ ~-10 ~ 0 0 0 1 100 force
summon cataclysm:endermaptera ~10 ~-10 ~ {Tags:["endZombie","sighmonk_dragon_minion"]}
summon endermanoverhaul:end_islands_enderman ~-10 ~-10 ~ {Tags:["endZombie","sighmonk_dragon_minion"]}
summon irons_spellbooks:necromancer ~ ~-10 ~10 {Tags:["endZombie","sighmonk_dragon_minion"]}
summon born_in_chaos_v1:bone_imp ~ ~-10 ~-10 {Tags:["endZombie","sighmonk_dragon_minion"]}
effect give @e[tag=sighmonk_dragon_minion] minecraft:slow_falling 120 0 true
