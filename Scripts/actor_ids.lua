local config = require("config")
local util = require("util")
local dt_items = require("dt_items")

local actor_ids = {}

local bindings = {}

-- Full names are "<ClassType> /Game/Mods/..."; leading space anchors to the package path.
local function is_mod_class(class_full)
    return util.contains(class_full, " " .. config.MOD_PATH)
end

local function class_full_name(class)
    return util.is_valid(class) and util.full_name(class) or ""
end

local function same_actor_classes(row, item)
    for _, entry in ipairs(config.CLASS_FIELDS) do
        if class_full_name(row[entry.field]) ~= class_full_name(item[entry.field]) then
            return false
        end
    end
    return true
end

-- Recover the row ID this item got in an earlier session/load from the ID
-- already stamped on its mod actor CDOs. Returns nil if absent or ambiguous.
function actor_ids.recover_row_id(dt, item, reserved_ids)
    local recovered_id
    for _, entry in ipairs(config.CLASS_FIELDS) do
        local class = item[entry.field]
        if is_mod_class(class_full_name(class)) then
            local cdo = class:GetCDO()
            local id = util.is_valid(cdo) and util.fname_text(cdo.ID) or nil
            if id and id:match(config.ITEM_ID_PATTERN) and not reserved_ids[id] then
                local row = dt:FindRow(id)
                if row and same_actor_classes(row, item) then
                    if recovered_id and recovered_id ~= id then
                        return nil
                    end
                    recovered_id = id
                end
            end
        end
    end
    return recovered_id
end

local function assign_actor_class_id(item, entry, id, mod_name, index)
    local label = entry.label
    local function skip(reason, ...)
        util.log("Skip %s ID for %s[%d]: " .. reason, label, mod_name, index, ...)
    end

    local class_obj = util.get(item, entry.field)
    if class_obj == nil then
        return
    end
    if not util.is_valid(class_obj) then
        return skip("class reference is invalid")
    end

    local class_full = util.full_name(class_obj)
    local cdo = util.call(class_obj, "GetCDO")
    if not util.is_valid(cdo) then
        return skip("no valid class default object (%s)", class_full)
    end

    local current_id = util.fname_text(util.get(cdo, "ID"))
    if current_id == nil then
        return skip("%s has no readable 'ID' property", class_full)
    end

    local binding = bindings[class_full]
    local bound_id = binding and binding.id or current_id
    if bound_id ~= id and not util.is_empty_id(bound_id) then
        return skip("%s already uses ID '%s'; give each dynamic item its own %s", class_full, bound_id, label)
    end
    -- Never mutate vanilla CDOs when a custom item reuses a base-game actor class.
    if not is_mod_class(class_full) then
        return skip("only classes under %s are bound (%s)", config.MOD_PATH, class_full)
    end

    if util.is_empty_id(current_id) then
        local ok, readback = pcall(function()
            cdo.ID = FName(id)
            return util.fname_text(cdo.ID)
        end)
        if not ok or readback ~= id then
            util.log("Failed assigning %s ID '%s' on %s: %s", label, id, class_full, tostring(readback))
            return
        end
        util.log("Assigned %s ID '%s' on %s", label, id, class_full)
    elseif current_id ~= id then
        return
    end
    bindings[class_full] = { id = id, field = entry.field, label = label }
end

function actor_ids.stamp_item(item, id, mod_name, index)
    for _, entry in ipairs(config.CLASS_FIELDS) do
        assign_actor_class_id(item, entry, id, mod_name, index)
    end
end

-- Runs before BeginPlay so Blueprint ReceiveBeginPlay sees the row ID even on instances constructed before CDO stamping.
function actor_ids.bind_instance(context)
    if next(bindings) == nil then
        return
    end
    local actor = context:get()
    if not util.is_valid(actor) then
        return
    end

    local class_full = util.full_name(actor:GetClass())
    local binding = bindings[class_full]
    if binding == nil or not util.is_empty_id(util.fname_text(actor.ID)) then
        return
    end

    local dt = dt_items.find()
    local row = dt and dt:FindRow(binding.id)
    if row == nil or util.full_name(row[binding.field]) ~= class_full then
        return
    end

    actor.ID = FName(binding.id)
    local actual_id = util.fname_text(actor.ID)
    if actual_id ~= binding.id then
        util.log("Failed binding %s instance ID '%s': %s read back '%s'", binding.label, binding.id,
            util.full_name(actor), tostring(actual_id))
    end
end

return actor_ids
