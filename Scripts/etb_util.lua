local config = require("etb_config")

local util = {}

function util.log(fmt, ...)
    local ok, message = pcall(string.format, fmt, ...)
    if not ok then
        message = tostring(fmt)
    end
    print("[" .. config.MOD_NAME .. "] " .. message)
end

function util.is_valid_object(obj)
    if obj == nil then
        return false
    end
    local ok, valid = pcall(function()
        return obj:IsValid()
    end)
    return ok and valid == true
end

function util.get_full_name(obj)
    local ok, name = pcall(function()
        return obj:GetFullName()
    end)
    if ok and name ~= nil then
        return name
    end
    return ""
end

function util.fname_to_string(value)
    if value == nil then
        return nil
    end
    local ok, text = pcall(function()
        return value:ToString()
    end)
    if not ok or type(text) ~= "string" then
        return nil
    end
    return text
end

function util.is_empty_id(name)
    return name == "" or name == config.NONE_FNAME_STRING
end

return util
