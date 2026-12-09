$puffish_skills points set @s base $(amount) $(source)
execute if entity @s[tag=sighmonk_class_melee] run puffish_skills points add @s melee 1
execute if entity @s[tag=sighmonk_class_ranger] run puffish_skills points add @s ranger 1
execute if entity @s[tag=sighmonk_class_summoner] run puffish_skills points add @s summoner 1
execute if entity @s[tag=sighmonk_class_arcanist] run puffish_skills points add @s arcanist 1
execute if entity @s[tag=sighmonk_tree_melee_skirmisher] run puffish_skills points add @s melee_skirmisher 1
execute if entity @s[tag=sighmonk_tree_melee_juggernaut] run puffish_skills points add @s melee_juggernaut 1
execute if entity @s[tag=sighmonk_tree_ranger_gunner] run puffish_skills points add @s ranger_gunner 1
execute if entity @s[tag=sighmonk_tree_ranger_marksman] run puffish_skills points add @s ranger_marksman 1
execute if entity @s[tag=sighmonk_tree_summoner_fighter] run puffish_skills points add @s summoner_fighter 1
execute if entity @s[tag=sighmonk_tree_summoner_artillery] run puffish_skills points add @s summoner_artillery 1
execute if entity @s[tag=sighmonk_tree_arcanist_spellslinger] run puffish_skills points add @s arcanist_spellslinger 1
execute if entity @s[tag=sighmonk_tree_arcanist_archmage] run puffish_skills points add @s arcanist_archmage 1
