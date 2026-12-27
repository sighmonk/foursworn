// Jake's Build Tools ships only datapack carriers (warped fungus on a stick,
// iron pickaxe, carved pumpkin, ...). Register real items in the mod namespace
// so EMI shows them under Jake's Build Tools and each recipe keeps its own
// output; JBT's functions and predicates keep working through custom_data and
// custom_model_data.
const JBT_NAMESPACE = 'mr_jakes_buildtools'

const JBT_DataComponents = Java.loadClass('net.minecraft.core.component.DataComponents')
const JBT_CustomData = Java.loadClass('net.minecraft.world.item.component.CustomData')
const JBT_CustomModelData = Java.loadClass('net.minecraft.world.item.component.CustomModelData')
const JBT_CompoundTag = Java.loadClass('net.minecraft.nbt.CompoundTag')
const JBT_Stats = Java.loadClass('net.minecraft.stats.Stats')
const JBT_ResourceLocation = Java.loadClass('net.minecraft.resources.ResourceLocation')
const JBT_JsonParser = Java.loadClass('com.google.gson.JsonParser')
const JBT_ItemProperties = Java.loadClass('net.minecraft.world.item.Item$Properties')
const JBT_BlockItem = Java.loadClass('net.minecraft.world.item.BlockItem')
const JBT_BundleItem = Java.loadClass('net.minecraft.world.item.BundleItem')
const JBT_MinecraftBlocks = Java.loadClass('net.minecraft.world.level.block.Blocks')
const JBT_FoodProperties = Java.loadClass('net.minecraft.world.food.FoodProperties')
const JBT_JavaOptional = Java.loadClass('java.util.Optional')
const JBT_JavaList = Java.loadClass('java.util.List')

const JBT_CLICK_TOOLS = [
  {
    id: 'iron_trowel',
    cmd: 102201,
    maxDamage: 750,
    parent: 'minecraft:item/iron_trowel',
    data: [['jbt_trowel', true], ['jbt_trowel_iron', true]]
  },
  {
    id: 'diamond_trowel',
    cmd: 102203,
    maxDamage: 4500,
    parent: 'minecraft:item/diamond_trowel',
    data: [['jbt_trowel', true], ['jbt_trowel_diamond', true]]
  },
  {
    id: 'iron_chisel',
    cmd: 102202,
    maxDamage: 350,
    parent: 'minecraft:item/iron_chisel',
    data: [['jbt_chisel', true], ['jbt_chisel_iron', true]]
  },
  {
    id: 'diamond_chisel',
    cmd: 102204,
    maxDamage: 2100,
    parent: 'minecraft:item/diamond_chisel',
    data: [['jbt_chisel', true], ['jbt_chisel_diamond', true]]
  },
  {
    id: 'experience_flask',
    cmd: 1022091,
    parent: 'minecraft:item/experience_flask_0',
    data: [['jbt_flask', true]],
    states: [
      [1022092, 'minecraft:item/experience_flask_1'],
      [1022093, 'minecraft:item/experience_flask_2'],
      [1022094, 'minecraft:item/experience_flask_3']
    ]
  },
  {
    id: 'grass_starter',
    cmd: 102209,
    maxDamage: 10,
    parent: 'minecraft:item/grass_starter',
    data: [['jbt_grass', true]]
  },
  {
    id: 'mob_bag',
    cmd: 102207,
    parent: 'minecraft:item/mob_bag_empty',
    data: [['jbt_bag', true]],
    states: [[102208, 'minecraft:item/mob_bag_full']]
  },
  {
    id: 'tape_measure',
    cmd: 1022095,
    parent: 'minecraft:item/tape_measure_in',
    data: [['jbt_tape', true], ['jbt_tape_open', false]],
    states: [[1022096, 'minecraft:item/tape_measure_out']]
  },
  {
    id: 'void_bucket',
    cmd: 102206,
    parent: 'minecraft:item/void_bucket',
    data: [['jbt_bucket', true]]
  },
  {
    id: 'wrench',
    cmd: 1022097,
    maxDamage: 5000,
    parent: 'minecraft:item/wrench',
    data: [['jbt_wrench', true]]
  }
]

function jbtCustomData(entries) {
  const tag = new JBT_CompoundTag()
  entries.forEach(([key, value]) => {
    if (typeof value === 'boolean') tag.putBoolean(key, value)
    else tag.putInt(key, value)
  })
  return JBT_CustomData.of(tag)
}

function jbtComponent(builder, cmd, entries) {
  builder.component(JBT_DataComponents.CUSTOM_MODEL_DATA, new JBT_CustomModelData(cmd))
  if (entries) builder.component(JBT_DataComponents.CUSTOM_DATA, jbtCustomData(entries))
  return builder
}

function jbtModel(builder, parent, states) {
  builder.modelGenerator(m => {
    m.parent(JBT_ResourceLocation.parse(parent))
    if (states && states.length > 0) {
      m.custom(json => {
        const body = states.map(([cmd, model]) => `{"predicate":{"custom_model_data":${cmd}},"model":"${model}"}`).join(',')
        json.add('overrides', JBT_JsonParser.parseString(`[${body}]`))
      })
    }
  })
  return builder
}

function jbtClickable(builder) {
  builder.use((level, player, hand) => {
    if (!level.isClientSide()) {
      const stack = player.getItemInHand(hand)
      player.awardStat(JBT_Stats.ITEM_USED.get(stack.getItem()))
    }
    return false
  })
}

function jbtProperties(cmd, entries) {
  const props = new JBT_ItemProperties()
  props.stacksTo(1)
  props.component(JBT_DataComponents.CUSTOM_MODEL_DATA, new JBT_CustomModelData(cmd))
  if (entries) props.component(JBT_DataComponents.CUSTOM_DATA, jbtCustomData(entries))
  return props
}

StartupEvents.registry('item', event => {
  JBT_CLICK_TOOLS.forEach(tool => {
    const builder = event.create(`${JBT_NAMESPACE}:${tool.id}`)
    if (tool.maxDamage > 0) builder.maxDamage(tool.maxDamage)
    else builder.unstackable()
    jbtComponent(builder, tool.cmd, tool.data)
    jbtModel(builder, tool.parent, tool.states)
    jbtClickable(builder)
  })

  const hardhat = event.create(`${JBT_NAMESPACE}:hardhat`)
  hardhat.unstackable()
  jbtComponent(hardhat, 102205, null)
  jbtModel(hardhat, 'minecraft:item/hard_hat', [[102206, 'minecraft:item/foreman_hard_hat']])

  const magnet = event.create(`${JBT_NAMESPACE}:item_magnet`)
  magnet.unstackable()
  jbtComponent(magnet, 1022095, [['jbt_magnet', true]])
  jbtModel(magnet, 'minecraft:item/item_magnet')

  const hammer = event.create(`${JBT_NAMESPACE}:hammer`, 'kubejs:pickaxe')
  hammer.modifyTier(tier => tier.setUses(1800))
  jbtComponent(hammer, 102211, [['jbt_hammer', true]])
  jbtModel(hammer, 'minecraft:item/hammer')

  event.createCustom(`${JBT_NAMESPACE}:rope_ladder`, () => {
    const props = jbtProperties(1022099, [['jbt_ladder', true]])
    props.stacksTo(64)
    return new JBT_BlockItem(JBT_MinecraftBlocks.LADDER, props)
  })

  event.createCustom(`${JBT_NAMESPACE}:void_bundle`, () => {
    const props = jbtProperties(1022095, [['jbt_bundle', true]])
    const food = new JBT_FoodProperties(0, 0.0, true, 2147483648.0, JBT_JavaOptional.empty(), JBT_JavaList.of())
    props.component(JBT_DataComponents.FOOD, food)
    return new JBT_BundleItem(props)
  })
})
