local config = require("config")
local util = require("util")
local dt_items = require("dt_items")
local mod_actors = require("mod_actors")
local actor_ids = require("actor_ids")
local item_registry = require("item_registry")
local scheduler = require("scheduler")

local loader = {}

local announced_ready = false
local current_dt_addr = nil

local function reset_dt_state()
    announced_ready = false
    current_dt_addr = nil
    item_registry.reset_applied()
end

local function inject_all()
    local dt = dt_items.find()
    local row_struct = dt_items.row_struct(dt)
    local row_count = dt_items.row_count(dt)
    -- Wait until DT_Items finishes deserializing its rows (empty right after construction).
    if row_struct == nil or row_count == 0 then
        return false, false
    end

    -- A different DT_Items instance (e.g. reloaded after GC) needs every row re-applied.
    local addr = dt_items.address(dt)
    if addr ~= nil and addr ~= current_dt_addr then
        current_dt_addr = addr
        item_registry.reset_applied()
    end

    local expected_type = util.full_name(row_struct)
    if not announced_ready then
        announced_ready = true
        util.log("DT_Items is ready (RowStruct: %s, rows: %d).", expected_type, row_count)
    end

    mod_actors.prune()
    if expected_type == "" then
        return false, false
    end

    local any_empty = false
    for _, candidate in ipairs(mod_actors.all()) do
        local ok, status = pcall(item_registry.sync_actor, dt, expected_type, candidate)
        if not ok then
            util.log("Failed processing %s: %s", tostring(candidate.mod_name), tostring(status))
        elseif status == "empty" then
            any_empty = true
        end
    end
    return true, any_empty
end

local function safe_apply(label)
    local ok, ready, any_empty = pcall(inject_all)
    if not ok then
        if label then
            util.log("%s error: %s", label, tostring(ready))
        end
        return false, false, false
    end
    return true, ready, any_empty
end

-- Some ModActors fill ItemRegistry after BeginPlay; poll briefly until they do.
local function start_empty_retry()
    scheduler.poll("empty_retry", config.EMPTY_RETRY_INTERVAL_MS, function()
        local ok, _, any_empty = safe_apply()
        return not (ok and any_empty)
    end, {
        max_attempts = config.EMPTY_RETRY_MAX_ATTEMPTS,
        on_exhausted = function()
            util.log("ItemRegistry on some mod is still empty after retries; skipping.")
        end,
    })
end

local function run_pass(label)
    local _, ready, any_empty = safe_apply(label)
    if any_empty then
        start_empty_retry()
    end
    return ready
end

-- DT_Items is empty right after construction; poll fast until deserialization finishes.
local function start_burst()
    scheduler.poll("burst", config.BURST_INTERVAL_MS, function()
        return run_pass()
    end, { max_attempts = config.BURST_MAX_ATTEMPTS })
end

local function schedule_pass(delay_ms)
    scheduler.once("pass", delay_ms, function()
        run_pass("Pass")
    end)
end

-- Slow fallback poll until DT_Items is ready for the first time.
local function start_guard()
    scheduler.poll("guard", config.GUARD_INTERVAL_MS, function()
        local _, ready = safe_apply("Guard")
        if ready then
            util.log("Guard loop stopped; DT_Items is ready.")
        end
        return ready
    end)
end

local function on_begin_play_pre(context)
    local ok, err = pcall(actor_ids.bind_instance, context)
    if not ok then
        util.log("BeginPlay instance ID binding error: %s", tostring(err))
    end
end

local function on_begin_play_post(context)
    local actor = util.call(context, "get")
    if mod_actors.track(actor) then
        run_pass()
        schedule_pass(config.PASS_DELAY_MS)
    end
end

local function on_new_data_table(obj)
    if dt_items.is_dt_items(obj) then
        dt_items.cache(obj)
        reset_dt_state()
        util.log("DT_Items constructed: %s", util.full_name(obj))
        start_burst()
    end
end

function loader.start()
    local ok_pre, pre_error = pcall(RegisterBeginPlayPreHook, on_begin_play_pre)
    if not ok_pre then
        util.log("BeginPlay instance ID hook unavailable: %s", tostring(pre_error))
    end

    NotifyOnNewObject("/Script/Engine.DataTable", on_new_data_table)

    pcall(RegisterLoadMapPostHook, function()
        schedule_pass(config.PASS_DELAY_MS)
        start_burst()
    end)

    pcall(RegisterBeginPlayPostHook, on_begin_play_post)

    mod_actors.scan()
    start_guard()
    schedule_pass(config.INITIAL_PASS_DELAY_MS)

    util.log("Loaded (dynamic item mod loader). Waiting for DT_Items and ModActors...")
end

return loader
