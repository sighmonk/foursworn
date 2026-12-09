execute unless entity @s[tag=sighmonk_tree_summoner_fighter] unless entity @s[tag=sighmonk_tree_summoner_artillery] run return 0
puffish_skills skills unlock @s summoner summoner_path_fighter
puffish_skills skills unlock @s summoner summoner_path_artillery
tag @s remove sighmonk_pending_training_summoner
