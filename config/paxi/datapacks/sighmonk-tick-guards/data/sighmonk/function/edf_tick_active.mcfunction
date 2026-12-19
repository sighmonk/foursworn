# Called once per tick from the endfight:tick override while EDF is live.
execute if entity @e[type=minecraft:ender_dragon] run function sighmonk:edf_tick_live
execute unless entity @e[type=minecraft:ender_dragon] if entity @e[tag=miniboss] run function sighmonk:edf_tick_live
execute unless entity @e[type=minecraft:ender_dragon] unless entity @e[tag=miniboss] run function sighmonk:edf_tick_cleanup
