local config = require("config")

local util = {}

function util.log(fmt, ...)
    local ok, message = pcall(string.format, fmt, ...)
    print("[" .. config.MOD_NAME .. "] " .. (ok and message or tostring(fmt)))
end

-- Drops extra return values; returns nil if fn raises.
function util.try(fn, ...)
    local ok, result = pcall(fn, ...)
    if ok then
        return result
    end
    return nil
end

function util.call(obj, method, ...)
    if obj == nil then
        return nil
    end
    return util.try(function(...)
        return obj[method](obj, ...)
    end, ...)
end

function util.get(obj, key)
    if obj == nil then
        return nil
    end
    return util.try(function()
        return obj[key]
    end)
end

function util.contains(text, needle)
    return type(text) == "string" and string.find(text, needle, 1, true) ~= nil
end

function util.ensure(tbl, key)
    local value = tbl[key]
    if value == nil then
        value = {}
        tbl[key] = value
    end
    return value
end

function util.is_valid(obj)
    return util.call(obj, "IsValid") == true
end

function util.full_name(obj)
    local name = util.call(obj, "GetFullName")
    return type(name) == "string" and name or ""
end

function util.fname_text(value)
    local text = util.call(value, "ToString")
    return type(text) == "string" and text or nil
end

function util.is_empty_id(name)
    return name == "" or name == config.EMPTY_FNAME
end

return util
