# Foursworn override of Darceno's Minecarts 1.4 vanillapluscarts:tick.
# Upstream runs ~50 world-wide @e selectors every tick even with no minecart loaded.
# forceload remove all stays unconditional so a removed cart cannot leave forced
# chunks behind; the speed and forceload body (vanillapluscarts:tick_carts) runs
# only while a minecart or chest minecart exists in any dimension.
forceload remove all
execute unless entity @e[type=minecraft:minecart] unless entity @e[type=minecraft:chest_minecart] run return fail
function vanillapluscarts:tick_carts
