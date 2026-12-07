local config = require("config")
local util = require("util")

local mod_actors = {}

local candidates = {}
local by_class = {}
local warned_wrong_type = {}

function mod_actors.all()
    return candidates
end

-- "<Type> /Game/Mods/<ModName>/..." -> "<ModName>"
local function mod_name_from_class(class_full)
    local start = string.find(class_full, config.MOD_PATH, 1, true)
    if start ~= nil then
        local rest = class_full:sub(start + #config.MOD_PATH)
        return rest:match("^([^/]*)/") or rest:match("^([^.]*)%.") or rest
    end
    return class_full ~= "" and class_full or "UnknownMod"
end

-- Returns (registry, ue4ss_type) or (nil, nil).
function mod_actors.read_registry(actor)
    local registry = util.get(actor, config.REGISTRY_FIELD)
    if not util.is_valid(registry) then
        return nil, nil
    end
    return registry, util.call(registry, "type")
end

function mod_actors.track(actor)
    if not util.is_valid(actor) then
        return false
    end

    local class = util.call(actor, "GetClass")
    if class == nil then
        return false
    end

    local mod_class = util.full_name(class)
    local class_name = util.fname_text(util.call(class, "GetFName"))
    local is_mod_actor = class_name == config.MOD_ACTOR_CLASS_NAME
        or util.contains(mod_class, config.MOD_PATH)
    if not is_mod_actor or mod_class == "" then
        return false
    end

    local candidate = by_class[mod_class]
    if candidate ~= nil then
        candidate.actor = actor
        return true
    end

    local mod_name = mod_name_from_class(mod_class)
    local _, registry_type = mod_actors.read_registry(actor)
    if registry_type == nil then
        return false
    end
    if registry_type ~= "TArray" then
        if not warned_wrong_type[mod_class] then
            warned_wrong_type[mod_class] = true
            util.log("Skip %s: '%s' has unsupported type '%s' (expected TArray<ST_Item>)",
                mod_name, config.REGISTRY_FIELD, tostring(registry_type))
        end
        return false
    end

    candidate = { actor = actor, mod_class = mod_class, mod_name = mod_name }
    by_class[mod_class] = candidate
    table.insert(candidates, candidate)
    util.log("ModActor candidate: %s (%s)", mod_name, mod_class)
    return true
end

function mod_actors.prune()
    local alive = {}
    for _, candidate in ipairs(candidates) do
        if util.is_valid(candidate.actor) then
            table.insert(alive, candidate)
        else
            by_class[candidate.mod_class] = nil
        end
    end
    candidates = alive
end

function mod_actors.scan()
    local actors = util.try(FindAllOf, "Actor")
    if type(actors) ~= "table" then
        return
    end
    for _, actor in ipairs(actors) do
        mod_actors.track(actor)
    end
end

return mod_actors
