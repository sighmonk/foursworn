# Foursworn override of EDF Remastered 5.0.2 endfight:tick.
# Upstream runs ~24 world-wide @e/@a selectors every tick even when no Ender dragon
# or miniboss exists. The body lives in sighmonk:edf_tick_live and runs only while
# EDF is active; sighmonk:edf_tick_cleanup runs the dead-dragon cleanup once when
# the dragon and the miniboss are both gone. The monument marker still settles
# every tick, as upstream does.
execute unless score #live sighmonk_tick matches 1 if entity @e[type=minecraft:ender_dragon] run scoreboard players set #live sighmonk_tick 1
execute unless score #live sighmonk_tick matches 1 if entity @e[tag=miniboss] run scoreboard players set #live sighmonk_tick 1
execute if score #live sighmonk_tick matches 1 run function sighmonk:edf_tick_active

# End Monument Marker needed. Does it exist? If not, spawn one in, and teleport it down
execute as @e[tag=monumentMarker] at @s if block ~ ~-1 ~ air run tp ~ ~-1 ~
