local config = require("config")
local util = require("util")

local dt_items = {}

local cached

function dt_items.is_dt_items(obj)
    return util.is_valid(obj) and util.contains(util.full_name(obj), config.DT_ITEMS_NAME)
end

function dt_items.cache(dt)
    cached = dt
end

local function cache_found(dt, source)
    cached = dt
    util.log("DT_Items found via %s -> %s", source, util.full_name(dt))
    return dt
end

function dt_items.find()
    if dt_items.is_dt_items(cached) then
        return cached
    end
    cached = nil

    for _, path in ipairs(config.DT_ITEMS_PATHS) do
        local obj = util.try(StaticFindObject, path)
        if dt_items.is_dt_items(obj) then
            return cache_found(obj, string.format("StaticFindObject('%s')", path))
        end
    end

    local tables = util.try(FindAllOf, "DataTable")
    if type(tables) == "table" then
        for _, dt in ipairs(tables) do
            if dt_items.is_dt_items(dt) then
                return cache_found(dt, "FindAllOf")
            end
        end
    end
    return nil
end

function dt_items.row_struct(dt)
    if not util.is_valid(dt) then
        return nil
    end
    return util.call(dt, "GetRowStruct")
end

function dt_items.row_count(dt)
    local names = util.call(dt, "GetRowNames")
    return type(names) == "table" and #names or 0
end

function dt_items.address(dt)
    return util.call(dt, "GetAddress")
end

return dt_items
