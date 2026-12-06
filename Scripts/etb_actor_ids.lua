local config = require("etb_config")
local util = require("etb_util")
local state = require("etb_state")
local dt_items = require("etb_dt_items")

local actor_ids = {}

local function is_mod_class(class_full)
    return string.find(class_full, " " .. config.MOD_ACTOR_PATH_HINT, 1, true) ~= nil
end

local function class_name(class)
    return util.is_valid_object(class) and util.get_full_name(class) or ""
end

function actor_ids.find_existing_row_id(dt, item, reserved_ids)
    local recovered_id
    for _, entry in ipairs(config.ACTOR_CLASS_PROPERTIES) do
        local class = item[entry.property]
        if is_mod_class(class_name(class)) then
            local cdo = class:GetCDO()
            local id = util.is_valid_object(cdo) and util.fname_to_string(cdo.ID) or nil
            if id and id:match("^CUSTOM_ITEMS_%d%d+$") and not reserved_ids[id] then
                local row = dt:FindRow(id)
                if row then
                    local matches = true
                    for _, field in ipairs(config.ACTOR_CLASS_PROPERTIES) do
                        local property = field.property
                        if class_name(row[property]) ~= class_name(item[property]) then
                            matches = false
                            break
                        end
                    end
                    if matches then
                        if recovered_id and recovered_id ~= id then
                            return nil
                        end
                        recovered_id = id
                    end
                end
            end
        end
    end
    return recovered_id
end

local function assign_actor_class_id(struct_obj, property_name, label, id, mod_name, index)
    local ok_prop, class_obj = pcall(function()
        return struct_obj[property_name]
    end)
    if not ok_prop or class_obj == nil then
        return
    end

    if not util.is_valid_object(class_obj) then
        util.log("Skip %s[%d] %s: class reference is invalid", mod_name, index, label)
        return
    end

    local class_full = util.get_full_name(class_obj)
    local ok_cdo, cdo = pcall(function()
        return class_obj:GetCDO()
    end)
    if not ok_cdo or not util.is_valid_object(cdo) then
        util.log("Skip %s[%d] %s: no valid class default object (%s)", mod_name, index, label, class_full)
        return
    end

    local ok_cur, current = pcall(function()
        return cdo.ID
    end)
    local current_name = ok_cur and util.fname_to_string(current) or nil
    if current_name == nil then
        util.log("Skip %s ID for %s[%d]: %s has no readable 'ID' property", label, mod_name, index, class_full)
        return
    end

    local binding = state.actor_class_bindings[class_full]
    local existing_id = binding and binding.id or current_name
    if existing_id ~= id and not util.is_empty_id(existing_id) then
        util.log("Skip %s ID for %s[%d]: %s already uses ID '%s'; give each dynamic item its own %s",
            label, mod_name, index, class_full, existing_id, label)
        return
    end
    if not is_mod_class(class_full) then
        util.log("Skip %s ID for %s[%d]: only classes under %s are bound (%s)",
            label, mod_name, index, config.MOD_ACTOR_PATH_HINT, class_full)
        return
    end

    if util.is_empty_id(current_name) then
        local ok_set, readback = pcall(function()
            cdo.ID = FName(id)
            return util.fname_to_string(cdo.ID)
        end)
        if not ok_set or readback ~= id then
            util.log("Failed assigning %s ID '%s' on %s: %s", label, id, class_full, tostring(readback))
            return
        end
        util.log("Assigned %s ID '%s' on %s", label, id, class_full)
    elseif current_name ~= id then
        return
    end
    state.actor_class_bindings[class_full] = { id = id, property = property_name, label = label }
end

function actor_ids.assign_item_actor_ids(struct_obj, id, mod_name, index)
    for _, entry in ipairs(config.ACTOR_CLASS_PROPERTIES) do
        assign_actor_class_id(struct_obj, entry.property, entry.label, id, mod_name, index)
    end
end

function actor_ids.bind_instance(context)
    if next(state.actor_class_bindings) == nil then
        return
    end
    local actor = context:get()
    if not util.is_valid_object(actor) then
        return
    end

    local class_full = util.get_full_name(actor:GetClass())
    local binding = state.actor_class_bindings[class_full]
    if binding == nil or not util.is_empty_id(util.fname_to_string(actor.ID)) then
        return
    end

    local dt = dt_items.find()
    if dt == nil then
        return
    end
    local row = dt:FindRow(binding.id)

    if row == nil or util.get_full_name(row[binding.property]) ~= class_full then
        return
    end

    actor.ID = FName(binding.id)
    local actual_id = util.fname_to_string(actor.ID)
    if actual_id ~= binding.id then
        util.log("Failed binding %s instance ID '%s': %s read back '%s'", binding.label, binding.id,
            util.get_full_name(actor), tostring(actual_id))
    end
end

return actor_ids
