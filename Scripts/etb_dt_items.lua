local config = require("etb_config")
local util = require("etb_util")
local state = require("etb_state")

local dt_items = {}

function dt_items.looks_like(obj)
    if not util.is_valid_object(obj) then
        return false
    end
    local full_name = util.get_full_name(obj)
    for _, hint in ipairs(config.DT_ITEMS_NAME_HINTS) do
        if string.find(full_name, hint, 1, true) ~= nil then
            return true
        end
    end
    return false
end

function dt_items.find()
    if util.is_valid_object(state.cached_dt) and dt_items.looks_like(state.cached_dt) then
        return state.cached_dt
    end
    state.cached_dt = nil

    for _, path in ipairs(config.DT_ITEMS_PATHS) do
        local ok, obj = pcall(StaticFindObject, path)
        if ok and dt_items.looks_like(obj) then
            state.cached_dt = obj
            util.log("DT_Items found via StaticFindObject('%s') -> %s", path, util.get_full_name(obj))
            return obj
        end
    end

    local ok, tables = pcall(FindAllOf, "DataTable")
    if ok and type(tables) == "table" then
        for _, table_object in ipairs(tables) do
            if dt_items.looks_like(table_object) then
                state.cached_dt = table_object
                util.log("DT_Items found via FindAllOf -> %s", util.get_full_name(table_object))
                return table_object
            end
        end
    end

    return nil
end

function dt_items.get_row_struct(dt)
    if not util.is_valid_object(dt) then
        return nil
    end
    local ok, row_struct = pcall(function()
        return dt:GetRowStruct()
    end)
    if not ok then
        return nil
    end
    return row_struct
end

function dt_items.has_rows(dt)
    local ok, names = pcall(function()
        return dt:GetRowNames()
    end)
    return ok and type(names) == "table" and #names > 0
end

return dt_items
