// Jake's Build Tools hardhat is a real item now instead of a carved pumpkin,
// so right-click equips it into the head slot manually. CustomHeadLayer renders
// any head item with its item model, including the hard_hat model's head display.
const EquipmentSlot = Java.loadClass('net.minecraft.world.entity.EquipmentSlot')

ItemEvents.rightClicked('mr_jakes_buildtools:hardhat', event => {
  const player = event.player
  if (!player || !player.isServerPlayer()) return
  if (!player.getItemBySlot(EquipmentSlot.HEAD).isEmpty()) return

  event.cancel()
  const equipped = event.item.copy()
  equipped.setCount(1)
  player.setItemSlot(EquipmentSlot.HEAD, equipped)
  event.item.shrink(1)
})
