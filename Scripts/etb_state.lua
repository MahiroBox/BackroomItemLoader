local state = {}

function state.reset()
    state.cached_dt = nil
    state.announced_ready = false
    state.current_dt_addr = nil

    state.candidates = {}
    state.candidate_by_class = {}

    state.class_assigned_ids = {}
    state.actor_class_bindings = {}
    state.allocated_ids = {}
    state.next_item_index = 1
    state.applied_indices = {}
    state.warned_wrong_type = {}

    state.guard_handle = nil
    state.burst_handle = nil
    state.burst_attempts = 0
    state.pass_handle = nil
    state.empty_retry_handle = nil
    state.empty_retry_attempts = 0
end

state.reset()

return state
