// One backpack is free to carry; each extra Sophisticated Backpack weighs the
// player down. Inventory, offhand, the Curios back slot and backpacks nested
// inside another backpack all count.
const BACKPACK_WEIGHT_IDS = new Set([
  'sophisticatedbackpacks:backpack',
  'sophisticatedbackpacks:copper_backpack',
  'sophisticatedbackpacks:iron_backpack',
  'sophisticatedbackpacks:gold_backpack',
  'sophisticatedbackpacks:diamond_backpack',
  'sophisticatedbackpacks:netherite_backpack'
])
const BACKPACK_WEIGHT_CHECK_INTERVAL = 10
const BACKPACK_WEIGHT_EFFECT_DURATION = 20
const BACKPACK_WEIGHT_MAX_COUNT = 16
const BACKPACK_WEIGHT_MAX_DEPTH = 4

let backpackWeightCuriosApi
let backpackWeightWrapper
let backpackWeightWarned = false

function backpackWeightIsBackpack(id) {
  return BACKPACK_WEIGHT_IDS.has(`${id}`)
}

function backpackWeightAmplifier(count) {
  return count >= 2 ? 3 * (count - 1) : -1
}

function backpackWeightWarn(error) {
  if (backpackWeightWarned) return
  backpackWeightWarned = true
  console.warn(`[sighmonk] backpack weight check skipped: ${error}`)
}

// Only top-level backpacks may create a wrapper through fromStack; deeper ones
// are inspected only when their wrapper is already loaded, so the scan never
// mutates nested inventory data.
function backpackWeightNestedCount(stack, depth, existingOnly) {
  if (depth <= 0) return 0

  let wrapper
  try {
    if (!backpackWeightWrapper) {
      backpackWeightWrapper = Java.loadClass('net.p3pp3rf1y.sophisticatedbackpacks.backpack.wrapper.BackpackWrapper')
    }
    if (existingOnly) {
      let existing = backpackWeightWrapper.fromExistingData(stack)
      if (!existing.isPresent()) return 0
      wrapper = existing.get()
    } else {
      wrapper = backpackWeightWrapper.fromStack(stack)
    }
    if (!wrapper) return 0
    let inventory = wrapper.getInventoryHandler()
    if (!inventory) return 0

    let total = 0
    for (let slot = 0; slot < inventory.getSlots() && total < BACKPACK_WEIGHT_MAX_COUNT; slot++) {
      let nested = inventory.getStackInSlot(slot)
      if (nested.isEmpty() || !backpackWeightIsBackpack(nested.id)) continue
      total += nested.count
      if (depth > 1 && total < BACKPACK_WEIGHT_MAX_COUNT) {
        total += backpackWeightNestedCount(nested, depth - 1, true)
      }
    }
    return total
  } catch (error) {
    backpackWeightWarn(error)
    return 0
  }
}

function backpackWeightCountInHandler(handler, existingOnly) {
  let total = 0
  if (!handler) return 0
  for (let slot = 0; slot < handler.getSlots() && total < BACKPACK_WEIGHT_MAX_COUNT; slot++) {
    // Rhino freezes a `const` declared inside a loop at its first iteration; use
    // `let` instead (#572).
    let stack = handler.getStackInSlot(slot)
    if (stack.isEmpty() || !backpackWeightIsBackpack(stack.id)) continue
    total += stack.count
    if (total < BACKPACK_WEIGHT_MAX_COUNT) {
      total += backpackWeightNestedCount(stack, BACKPACK_WEIGHT_MAX_DEPTH, existingOnly)
    }
  }
  return total
}

function backpackWeightCount(player) {
  let total = backpackWeightCountInHandler(player.inventory, false)
  if (total >= BACKPACK_WEIGHT_MAX_COUNT) return BACKPACK_WEIGHT_MAX_COUNT

  try {
    if (!backpackWeightCuriosApi) {
      backpackWeightCuriosApi = Java.loadClass('top.theillusivec4.curios.api.CuriosApi')
    }
    // Rhino throws "redeclaration of var" for `const` declared inside a try block
    // on every execution; use `let` instead (#572).
    let curiosInventory = backpackWeightCuriosApi.getCuriosInventory(player)
    if (curiosInventory.isPresent()) {
      total += backpackWeightCountInHandler(curiosInventory.get().getEquippedCurios(), false)
    }
  } catch (error) {
    backpackWeightWarn(error)
  }
  return Math.min(total, BACKPACK_WEIGHT_MAX_COUNT)
}

function backpackWeightApply(player) {
  if (player.isCreative() || player.isSpectator()) return
  const count = backpackWeightCount(player)
  const amplifier = backpackWeightAmplifier(count)
  if (amplifier < 0) return
  const duration = BACKPACK_WEIGHT_EFFECT_DURATION
  player.potionEffects.add('minecraft:slowness', duration, amplifier, false, false)
  if (count >= 4) {
    player.potionEffects.add('minecraft:weakness', duration, 2, false, false)
    player.potionEffects.add('minecraft:mining_fatigue', duration, 0, false, false)
  }
}

let backpackWeightTicks = 0

ServerEvents.tick(event => {
  backpackWeightTicks++
  if (backpackWeightTicks % BACKPACK_WEIGHT_CHECK_INTERVAL !== 0) return
  event.server.players.forEach(player => {
    try {
      backpackWeightApply(player)
    } catch (error) {
      backpackWeightWarn(error)
    }
  })
})
