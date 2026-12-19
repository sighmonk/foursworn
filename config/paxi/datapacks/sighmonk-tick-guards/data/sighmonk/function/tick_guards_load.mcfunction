# State objective for the endfight:tick guard. Starting #live at 1 makes the first
# tick run the dead-dragon cleanup once (it clears stale EDF music/bossbar state
# after a load) and drop to 0 when no dragon or miniboss is loaded.
scoreboard objectives add sighmonk_tick dummy
scoreboard players set #live sighmonk_tick 1
