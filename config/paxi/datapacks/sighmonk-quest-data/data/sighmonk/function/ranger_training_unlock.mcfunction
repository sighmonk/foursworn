execute unless entity @s[tag=sighmonk_tree_ranger_gunner] unless entity @s[tag=sighmonk_tree_ranger_marksman] run return 0
puffish_skills skills unlock @s ranger ranger_path_gunner
puffish_skills skills unlock @s ranger ranger_path_marksman
tag @s remove sighmonk_pending_training_ranger
