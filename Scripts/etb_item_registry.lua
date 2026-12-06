local config = require("etb_config")
local util = require("etb_util")
local state = require("etb_state")
local actor_ids = require("etb_actor_ids")

local item_registry = {}

local function get_or_allocate_item_id(dt, mod_class, index, item)
    local assigned = state.class_assigned_ids[mod_class]
    if assigned == nil then
        assigned = {}
        state.class_assigned_ids[mod_class] = assigned
    end

    local existing = assigned[index]
    if existing ~= nil then
        return existing
    end

    local ok_recovery, recovered = pcall(actor_ids.find_existing_row_id, dt, item, state.allocated_ids)
    if ok_recovery and recovered then
        state.allocated_ids[recovered] = true
        assigned[index] = recovered
        return recovered
    end

    local attempts = 0
    while true do
        attempts = attempts + 1
        if attempts > 100000 then
            error("Unable to allocate a free item id")
        end

        local candidate_id = string.format(config.ITEM_ID_FORMAT, state.next_item_index)
        state.next_item_index = state.next_item_index + 1

        if not state.allocated_ids[candidate_id] then
            local ok, row = pcall(function()
                return dt:FindRow(candidate_id)
            end)
            if not ok then
                error(row)
            end
            if row == nil then
                state.allocated_ids[candidate_id] = true
                assigned[index] = candidate_id
                return candidate_id
            end
        end
    end
end

function item_registry.register_from_actor(dt, expected_type, candidate)
    local actor = candidate.actor
    if not util.is_valid_object(actor) then
        return "invalid"
    end

    local ok_prop, arr = pcall(function()
        return actor[config.REGISTRY_PROPERTY]
    end)
    if not ok_prop or arr == nil then
        return "no_registry"
    end

    local ok_valid, valid = pcall(function()
        return arr:IsValid()
    end)
    if not ok_valid or not valid then
        return "no_registry"
    end

    local ok_arr_type, arr_type = pcall(function()
        return arr:type()
    end)
    if not ok_arr_type or arr_type ~= "TArray" then
        return "no_registry"
    end

    local ok_count, count = pcall(function()
        return arr:GetArrayNum()
    end)
    if not ok_count or type(count) ~= "number" or count <= 0 then
        return "empty"
    end

    local applied = state.applied_indices[candidate.mod_class]
    if applied == nil then
        applied = {}
        state.applied_indices[candidate.mod_class] = applied
    end

    local registered = 0
    for i = 1, count do
        if not applied[i] then
            local ok_item, err = pcall(function()
                local struct_obj = arr[i]
                if struct_obj == nil then
                    util.log("Reject %s[%d]: element is nil", candidate.mod_name, i)
                    return
                end

                local ok_st, st_type = pcall(function()
                    return struct_obj:type()
                end)
                if not ok_st or st_type ~= "UScriptStruct" then
                    util.log("Reject %s[%d]: element is not a UScriptStruct (got %s)",
                        candidate.mod_name, i, tostring(st_type))
                    return
                end

                local ok_sv, struct_valid = pcall(function()
                    return struct_obj:IsValid()
                end)
                if not ok_sv or not struct_valid then
                    util.log("Reject %s[%d]: invalid struct", candidate.mod_name, i)
                    return
                end

                local ok_name, actual_type = pcall(function()
                    return struct_obj:GetFullName()
                end)
                if not ok_name or actual_type ~= expected_type then
                    util.log("Reject %s[%d]: struct type mismatch (expected %s, got %s)",
                        candidate.mod_name, i, expected_type, tostring(actual_type))
                    return
                end

                local id = get_or_allocate_item_id(dt, candidate.mod_class, i, struct_obj)
                if dt:FindRow(id) == nil then
                    dt:AddRow(id, struct_obj)
                    registered = registered + 1
                    util.log("Registered '%s' (%s[%d])", id, candidate.mod_name, i)
                end
                actor_ids.assign_item_actor_ids(struct_obj, id, candidate.mod_name, i)
            end)
            if not ok_item then
                util.log("Item %s[%d] failed: %s", candidate.mod_name, i, tostring(err))
            end
            applied[i] = true
        end
    end

    if registered > 0 then
        util.log("Completed %s: +%d items registered (total %d)", candidate.mod_name, registered, count)
    end

    return "done"
end

return item_registry
