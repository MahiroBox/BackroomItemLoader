local config = require("etb_config")
local util = require("etb_util")
local state = require("etb_state")

local mod_actors = {}

local function is_mod_actor(actor)
    if not util.is_valid_object(actor) then
        return false
    end

    local ok_class, class = pcall(function()
        return actor:GetClass()
    end)
    if not ok_class or class == nil then
        return false
    end

    local ok_fname, class_fname = pcall(function()
        return class:GetFName():ToString()
    end)
    if ok_fname and class_fname == config.MOD_ACTOR_CLASS_NAME then
        return true
    end

    local ok_full, class_full = pcall(function()
        return class:GetFullName()
    end)
    if ok_full and type(class_full) == "string"
        and string.find(class_full, config.MOD_ACTOR_PATH_HINT, 1, true) ~= nil then
        return true
    end

    return false
end

local function get_mod_name(actor)
    local class_full = ""
    local ok, value = pcall(function()
        return actor:GetClass():GetFullName()
    end)
    if ok and type(value) == "string" then
        class_full = value
    end

    local start = string.find(class_full, config.MOD_ACTOR_PATH_HINT, 1, true)
    if start ~= nil then
        local rest = class_full:sub(start + #config.MOD_ACTOR_PATH_HINT)
        local slash = string.find(rest, "/", 1, true)
        if slash ~= nil then
            return rest:sub(1, slash - 1)
        end
        local dot = string.find(rest, ".", 1, true)
        if dot ~= nil then
            return rest:sub(1, dot - 1)
        end
        return rest
    end

    if class_full ~= "" then
        return class_full
    end
    return "UnknownMod"
end

local function read_registry(actor)
    local ok_prop, arr = pcall(function()
        return actor[config.REGISTRY_PROPERTY]
    end)
    if not ok_prop or arr == nil then
        return nil, nil
    end

    local ok_valid, valid = pcall(function()
        return arr:IsValid()
    end)
    if not ok_valid or not valid then
        return nil, nil
    end

    local ok_type, arr_type = pcall(function()
        return arr:type()
    end)
    if not ok_type then
        return nil, nil
    end

    return arr, arr_type
end

function mod_actors.add_candidate(actor)
    if not is_mod_actor(actor) then
        return false
    end

    local ok_class, class = pcall(function()
        return actor:GetClass()
    end)
    if not ok_class or class == nil then
        return false
    end

    local ok_full, mod_class = pcall(function()
        return class:GetFullName()
    end)
    if not ok_full or type(mod_class) ~= "string" then
        return false
    end

    local candidate = state.candidate_by_class[mod_class]
    if candidate ~= nil then
        candidate.actor = actor
        return true
    end

    local _, arr_type = read_registry(actor)
    if arr_type == nil then
        return false
    end
    if arr_type ~= "TArray" then
        if not state.warned_wrong_type[mod_class] then
            state.warned_wrong_type[mod_class] = true
            util.log("Skip %s: '%s' has unsupported type '%s' (expected TArray<ST_Item>)",
                get_mod_name(actor), config.REGISTRY_PROPERTY, tostring(arr_type))
        end
        return false
    end

    candidate = {
        actor = actor,
        mod_class = mod_class,
        mod_name = get_mod_name(actor),
    }
    state.candidate_by_class[mod_class] = candidate
    state.candidates[#state.candidates + 1] = candidate
    util.log("ModActor candidate: %s (%s)", candidate.mod_name, mod_class)
    return true
end

function mod_actors.refresh_candidates()
    local alive = {}
    for _, candidate in ipairs(state.candidates) do
        if util.is_valid_object(candidate.actor) then
            alive[#alive + 1] = candidate
        else
            state.candidate_by_class[candidate.mod_class] = nil
        end
    end
    state.candidates = alive
end

function mod_actors.scan_existing()
    local ok, actors = pcall(FindAllOf, "Actor")
    if not ok or type(actors) ~= "table" then
        return
    end
    for _, actor in ipairs(actors) do
        mod_actors.add_candidate(actor)
    end
end

return mod_actors
