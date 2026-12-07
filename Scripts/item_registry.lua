local config = require("config")
local util = require("util")
local actor_ids = require("actor_ids")
local mod_actors = require("mod_actors")

local item_registry = {}

local assigned_ids_by_class = {}
local allocated_ids = {}
local next_index = 1
-- Cleared when DT_Items reloads; assigned_ids_by_class stays so items keep the same IDs.
local applied_by_class = {}

function item_registry.reset_applied()
    applied_by_class = {}
end

-- Stable per (mod class, registry index): reuse, recover from CDO IDs, or allocate the next free ID.
local function resolve_row_id(dt, mod_class, index, item)
    local assigned = util.ensure(assigned_ids_by_class, mod_class)
    if assigned[index] ~= nil then
        return assigned[index]
    end

    local function claim(id)
        allocated_ids[id] = true
        assigned[index] = id
        return id
    end

    local recovered = util.try(actor_ids.recover_row_id, dt, item, allocated_ids)
    if recovered then
        return claim(recovered)
    end

    for _ = 1, config.MAX_ID_ALLOCATION_ATTEMPTS do
        local id = string.format(config.ITEM_ID_FORMAT, next_index)
        next_index = next_index + 1
        if not allocated_ids[id] and dt:FindRow(id) == nil then
            return claim(id)
        end
    end
    error("Unable to allocate a free item id")
end

local function validate_element(item, expected_type)
    if item == nil then
        return "element is nil"
    end
    local item_type = util.call(item, "type")
    if item_type ~= "UScriptStruct" then
        return string.format("element is not a UScriptStruct (got %s)", tostring(item_type))
    end
    if not util.is_valid(item) then
        return "invalid struct"
    end
    local actual_type = util.call(item, "GetFullName")
    if actual_type ~= expected_type then
        return string.format("struct type mismatch (expected %s, got %s)", expected_type, tostring(actual_type))
    end
    return nil
end

local function register_item(dt, expected_type, candidate, registry, index)
    local item = registry[index]
    local reason = validate_element(item, expected_type)
    if reason then
        util.log("Reject %s[%d]: %s", candidate.mod_name, index, reason)
        return false
    end

    local id = resolve_row_id(dt, candidate.mod_class, index, item)
    local added = dt:FindRow(id) == nil
    if added then
        dt:AddRow(id, item)
        util.log("Registered '%s' (%s[%d])", id, candidate.mod_name, index)
    end
    actor_ids.stamp_item(item, id, candidate.mod_name, index)
    return added
end

-- Returns "invalid" | "no_registry" | "empty" | "done".
function item_registry.sync_actor(dt, expected_type, candidate)
    local actor = candidate.actor
    if not util.is_valid(actor) then
        return "invalid"
    end

    local registry, registry_type = mod_actors.read_registry(actor)
    if registry_type ~= "TArray" then
        return "no_registry"
    end

    local count = util.call(registry, "GetArrayNum")
    if type(count) ~= "number" or count <= 0 then
        return "empty"
    end

    local applied = util.ensure(applied_by_class, candidate.mod_class)
    local registered = 0
    for index = 1, count do
        if not applied[index] then
            local ok, result = pcall(register_item, dt, expected_type, candidate, registry, index)
            if not ok then
                util.log("Item %s[%d] failed: %s", candidate.mod_name, index, tostring(result))
            elseif result then
                registered = registered + 1
            end
            -- Mark applied even on failure/rejection to avoid spamming logs on subsequent passes.
            applied[index] = true
        end
    end

    if registered > 0 then
        util.log("Completed %s: +%d items registered (total %d)", candidate.mod_name, registered, count)
    end
    return "done"
end

return item_registry
