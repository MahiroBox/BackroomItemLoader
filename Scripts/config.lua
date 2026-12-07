local config = {}

config.MOD_NAME = "BackroomItemLoader"

config.DT_ITEMS_PATHS = {
    "/Game/NewInventorySystem/DataTables/DT_Items.DT_Items",
    "/Game/NewInventorySystem/DataTables/DT_Items",
    "EscapeTheBackrooms/Content/NewInventorySystem/DataTables/DT_Items.DT_Items",
    "EscapeTheBackrooms/Content/NewInventorySystem/DataTables/DT_Items",
}

config.DT_ITEMS_NAME = "DT_Items"

config.REGISTRY_FIELD = "ItemRegistry"
config.MOD_PATH = "/Game/Mods/"
config.MOD_ACTOR_CLASS_NAME = "ModActor_C"

config.ITEM_ID_FORMAT = "CUSTOM_ITEMS_%02d"
config.ITEM_ID_PATTERN = "^CUSTOM_ITEMS_%d%d+$"
config.MAX_ID_ALLOCATION_ATTEMPTS = 100000

-- ST_Item class-reference fields whose CDO / instances carry the item ID.
config.CLASS_FIELDS = {
    { field = "ItemClass_7_1B9F45D646C17BE3D165859B1B9115D2", label = "ItemClass" },
    { field = "DroppedItemClass_22_43676C884E4B662FB11608B1C97180DE", label = "DroppedItemClass" },
}

config.EMPTY_FNAME = "None"

config.INITIAL_PASS_DELAY_MS = 1000
config.PASS_DELAY_MS = 250
config.GUARD_INTERVAL_MS = 3000
config.BURST_INTERVAL_MS = 500
config.BURST_MAX_ATTEMPTS = 120
config.EMPTY_RETRY_INTERVAL_MS = 500
config.EMPTY_RETRY_MAX_ATTEMPTS = 20

return config
