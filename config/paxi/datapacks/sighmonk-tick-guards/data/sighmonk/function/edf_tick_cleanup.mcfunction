# Dead-dragon cleanup from EDF Remastered's endfight:tick. Upstream ran these
# lines every tick; run them once when the dragon and the miniboss are both gone,
# then release the active flag.
execute unless entity @e[tag=ticked] run scoreboard players reset * musicTimer
execute unless entity @e[tag=music] run stopsound @a record endfight:boss.phase1
execute unless entity @e[tag=MAD] run stopsound @a record endfight:boss.phase2
execute unless entity @e[tag=ticked] run tag @a[tag=playerMusic] remove playerMusic
execute unless entity @e[tag=ticked] run tag @a[tag=playerMusic.timerInit] remove playerMusic.timerInit
execute unless entity @e[tag=ticked] run tag @a[tag=playerMusicMAD] remove playerMusicMAD
execute unless entity @e[tag=ticked] run tag @a[tag=playerMusicMAD.init] remove playerMusicMAD.init
execute unless entity @e[tag=ticked] run tag @a[tag=playerMusicMAD.timerInit] remove playerMusicMAD.timerInit
execute unless entity @e[tag=ticked] run scoreboard players reset * dragonAttackTimer
execute unless entity @e[tag=ticked] run scoreboard players reset * dragonHealth
execute unless entity @e[tag=ticked] run scoreboard players reset * customDragonPhase
execute unless entity @e[tag=miniboss] run bossbar set miniboss visible false
scoreboard players set #live sighmonk_tick 0
