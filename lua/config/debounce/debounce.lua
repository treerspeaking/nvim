-- Code inspired from https://github.com/okuuva/auto-save.nvim/blob/main/lua/auto-save/init.lua
local M = {}

--- @type table<integer, [uv.uv_timer_t, fun()]>
local timers_by_buffer = {}

--- @param buf number
--- @param timer uv.uv_timer_t
local function close_timer_and_clear_callback_buffer(buf, timer)
  if not timer:is_closing() then
    timer:close()
  end
  timers_by_buffer[buf] = nil
end

--- @param buf number
local function cancel_timer(buf)
  local entry = timers_by_buffer[buf]
  if entry then
    close_timer_and_clear_callback_buffer(buf, entry[1])
  end
end

--- @param buf number
--- @param duration number
--- @return boolean true If there is function already to restart, else return false
local function restart_timer(buf, duration)
  local entry = timers_by_buffer[buf]
  if entry then
    local timer = entry[1]
    if timer ~= nil then
      timer:start(duration, 0, entry[2])
      return true
    end
  end
  return false
end

local function execute_remaining_callback()
  for buf, entry in pairs(timers_by_buffer) do
    local timer, callback = entry[1], entry[2]
    close_timer_and_clear_callback_buffer(buf, timer)
    callback()
  end
end

--- @param buf number
--- @param timer uv.uv_timer_t
--- @param func fun()
local function create_schedule_wrapper(buf, timer, func)
  return function()
    close_timer_and_clear_callback_buffer(buf, timer)
    vim.schedule(function()
      func()
    end)
  end
end
--- @param lfn fun() The function to debounce
--- @param duration number The debounce duration
--- @return fun(buf: number) debounced The debounced function
local debounce = function(lfn, duration)
  local function inner_debounce(buf)
    -- instead of canceling the timer we could check if there is one already running for this buffer and restart it
    -- slightly faster and save an allocation
    if restart_timer(buf, duration) then
      return
    end
    local timer = assert(vim.uv.new_timer())
    local callback = create_schedule_wrapper(buf, timer, function()
      lfn()
    end)
    timer:start(duration, 0, callback)
    timers_by_buffer[buf] = { timer, callback }
  end
  return inner_debounce
end

M.debounce = debounce
M.cancel_timer = cancel_timer
M.execute_remaining_callback = execute_remaining_callback

return M
