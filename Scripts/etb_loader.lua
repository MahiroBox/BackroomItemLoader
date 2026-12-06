local config = require("etb_config")
local util = require("etb_util")
local state = require("etb_state")
local dt_items = require("etb_dt_items")
local mod_actors = require("etb_mod_actors")
local actor_ids = require("etb_actor_ids")
local item_registry = require("etb_item_registry")

local loader = {}

local function apply_all()
    local dt = dt_items.find()
    if not util.is_valid_object(dt) then
        return false, false
    end

    local row_struct = dt_items.get_row_struct(dt)
    if row_struct == nil or not dt_items.has_rows(dt) then
        return false, false
    end

    local ok_addr, addr = pcall(function()
        return dt:GetAddress()
    end)
    if not ok_addr then
        addr = nil
    end
    if addr ~= nil and addr ~= state.current_dt_addr then
        state.current_dt_addr = addr
        state.applied_indices = {}
    end

    if not state.announced_ready then
        state.announced_ready = true
        local row_count = 0
        local ok_names, names = pcall(function()
            return dt:GetRowNames()
        end)
        if ok_names and type(names) == "table" then
            row_count = #names
        end
        util.log("DT_Items is ready (RowStruct: %s, rows: %d).",
            tostring(util.get_full_name(row_struct)), row_count)
    end

    mod_actors.refresh_candidates()

    local ok_type, expected_type = pcall(function()
        return row_struct:GetFullName()
    end)
    if not ok_type or expected_type == nil then
        return false, false
    end

    local any_empty = false
    for _, candidate in ipairs(state.candidates) do
        local ok, status = pcall(item_registry.register_from_actor, dt, expected_type, candidate)
        if not ok then
            util.log("Failed processing %s: %s", tostring(candidate.mod_name), tostring(status))
        elseif status == "empty" then
            any_empty = true
        end
    end

    return true, any_empty
end

local function stop_empty_retry()
    if state.empty_retry_handle ~= nil then
        pcall(CancelDelayedAction, state.empty_retry_handle)
        state.empty_retry_handle = nil
    end
end

local function start_empty_retry()
    if state.empty_retry_handle ~= nil then
        return
    end
    state.empty_retry_attempts = 0
    state.empty_retry_handle = LoopInGameThreadWithDelay(config.EMPTY_RETRY_INTERVAL_MS, function()
        state.empty_retry_attempts = state.empty_retry_attempts + 1

        local ok, _, any_empty = pcall(apply_all)
        if not ok then
            stop_empty_retry()
            return
        end
        if not any_empty then
            stop_empty_retry()
            return
        end
        if state.empty_retry_attempts >= config.EMPTY_RETRY_MAX_ATTEMPTS then
            stop_empty_retry()
            util.log("ItemRegistry on some mod is still empty after retries; skipping.")
        end
    end)
end

local function stop_burst()
    if state.burst_handle ~= nil then
        pcall(CancelDelayedAction, state.burst_handle)
        state.burst_handle = nil
    end
end

local function start_burst()
    if state.burst_handle ~= nil then
        return
    end
    state.burst_attempts = 0
    state.burst_handle = LoopInGameThreadWithDelay(config.BURST_INTERVAL_MS, function()
        state.burst_attempts = state.burst_attempts + 1
        local ready, any_empty = false, false
        local ok, r, e = pcall(apply_all)
        if ok then
            ready, any_empty = r, e
        end
        if any_empty then
            start_empty_retry()
        end
        if ready or state.burst_attempts >= config.BURST_MAX_ATTEMPTS then
            stop_burst()
        end
    end)
end

local function schedule_pass(delay_ms)
    if state.pass_handle ~= nil then
        return
    end
    local handle
    handle = LoopInGameThreadWithDelay(delay_ms, function()
        pcall(CancelDelayedAction, handle)
        if state.pass_handle == handle then
            state.pass_handle = nil
        end
        local ok, result, any_empty = pcall(apply_all)
        if not ok then
            util.log("Pass error: %s", tostring(result))
        elseif any_empty then
            start_empty_retry()
        end
    end)
    state.pass_handle = handle
end

local function start_guard()
    if state.guard_handle ~= nil then
        return
    end
    state.guard_handle = LoopInGameThreadWithDelay(config.GUARD_INTERVAL_MS, function()
        local ok, ready = pcall(apply_all)
        if not ok then
            util.log("Guard error: %s", tostring(ready))
            return
        end
        if ready then
            pcall(CancelDelayedAction, state.guard_handle)
            state.guard_handle = nil
            util.log("Guard loop stopped; DT_Items is ready.")
        end
    end)
end

function loader.init()
    state.reset()

    local ok_pre, pre_error = pcall(function()
        RegisterBeginPlayPreHook(function(context)
            local ok, err = pcall(actor_ids.bind_instance, context)
            if not ok then
                util.log("BeginPlay instance ID binding error: %s", tostring(err))
            end
        end)
    end)
    if not ok_pre then
        util.log("BeginPlay instance ID hook unavailable: %s", tostring(pre_error))
    end

    NotifyOnNewObject("/Script/Engine.DataTable", function(constructed_object)
        if dt_items.looks_like(constructed_object) then
            state.cached_dt = constructed_object
            state.announced_ready = false
            state.current_dt_addr = nil
            state.applied_indices = {}
            util.log("DT_Items constructed: %s", util.get_full_name(constructed_object))
            start_burst()
        end
    end)

    pcall(function()
        RegisterLoadMapPostHook(function()
            schedule_pass(config.PASS_DELAY_MS)
            start_burst()
        end)
    end)

    pcall(function()
        RegisterBeginPlayPostHook(function(context)
            local ok, actor = pcall(function()
                return context:get()
            end)
            if not ok or not util.is_valid_object(actor) then
                return
            end
            if not mod_actors.add_candidate(actor) then
                return
            end

            local ok_apply, _, any_empty = pcall(apply_all)
            if ok_apply and any_empty then
                start_empty_retry()
            end

            schedule_pass(config.PASS_DELAY_MS)
        end)
    end)

    mod_actors.scan_existing()
    start_guard()
    schedule_pass(1000)

    util.log("Loaded (dynamic item mod loader). Waiting for DT_Items and ModActors...")
end

return loader
