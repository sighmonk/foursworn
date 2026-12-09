execute unless entity @s[tag=sighmonk_tree_melee_skirmisher] unless entity @s[tag=sighmonk_tree_melee_juggernaut] run return 0
puffish_skills skills unlock @s melee melee_path_skirmisher
puffish_skills skills unlock @s melee melee_path_juggernaut
tag @s remove sighmonk_pending_training_melee
