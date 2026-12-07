local util = require("util")

local scheduler = {}

local handles = {}

local function stop(name, handle)
    pcall(CancelDelayedAction, handle)
    if handles[name] == handle then
        handles[name] = nil
    end
end

-- Repeating game-thread timer; at most one per name (extra calls are ignored).
-- tick(attempt) returns true to stop. An error in tick also stops the timer.
-- opts.max_attempts: stop after that many ticks and then run opts.on_exhausted.
function scheduler.poll(name, interval_ms, tick, opts)
    if handles[name] ~= nil then
        return false
    end
    opts = opts or {}
    local attempts = 0
    local handle
    handle = LoopInGameThreadWithDelay(interval_ms, function()
        attempts = attempts + 1
        local ok, done = pcall(tick, attempts)
        if not ok then
            util.log("Timer '%s' error: %s", name, tostring(done))
            done = true
        elseif not done and opts.max_attempts and attempts >= opts.max_attempts then
            done = true
            if opts.on_exhausted then
                util.try(opts.on_exhausted)
            end
        end
        if done then
            stop(name, handle)
        end
    end)
    handles[name] = handle
    return true
end

-- Single deferred call; coalesced while one with the same name is pending.
function scheduler.once(name, delay_ms, fn)
    return scheduler.poll(name, delay_ms, function()
        fn()
        return true
    end)
end

return scheduler
