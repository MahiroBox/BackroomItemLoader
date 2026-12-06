local config = {}

config.MOD_NAME = "BackroomItemLoader"

config.DT_ITEMS_PATHS = {
    "/Game/NewInventorySystem/DataTables/DT_Items.DT_Items",
    "/Game/NewInventorySystem/DataTables/DT_Items",
    "EscapeTheBackrooms/Content/NewInventorySystem/DataTables/DT_Items.DT_Items",
    "EscapeTheBackrooms/Content/NewInventorySystem/DataTables/DT_Items",
}

config.DT_ITEMS_NAME_HINTS = {
    "NewInventorySystem/DataTables/DT_Items",
    "Content/NewInventorySystem/DataTables/DT_Items",
    "DT_Items",
}

config.REGISTRY_PROPERTY = "ItemRegistry"
config.MOD_ACTOR_PATH_HINT = "/Game/Mods/"
config.MOD_ACTOR_CLASS_NAME = "ModActor_C"

config.ITEM_ID_FORMAT = "CUSTOM_ITEMS_%02d"

config.ACTOR_CLASS_PROPERTIES = {
    { property = "ItemClass_7_1B9F45D646C17BE3D165859B1B9115D2", label = "ItemClass" },
    { property = "DroppedItemClass_22_43676C884E4B662FB11608B1C97180DE", label = "DroppedItemClass" },
}

config.NONE_FNAME_STRING = "None"

config.GUARD_INTERVAL_MS = 3000
config.BURST_INTERVAL_MS = 500
config.BURST_MAX_ATTEMPTS = 120
config.PASS_DELAY_MS = 250
config.EMPTY_RETRY_INTERVAL_MS = 500
config.EMPTY_RETRY_MAX_ATTEMPTS = 20

return config
