execute unless entity @s[tag=sighmonk_tree_arcanist_spellslinger] unless entity @s[tag=sighmonk_tree_arcanist_archmage] run return 0
puffish_skills skills unlock @s arcanist arcanist_path_spellslinger
puffish_skills skills unlock @s arcanist arcanist_path_archmage
tag @s remove sighmonk_pending_training_arcanist
