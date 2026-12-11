--- Determines if the given buffer is modifiable and if the condition from the config yields true for it
--- @param buf number
--- @return boolean
local function is_modifiable(buf)
  -- copy from auto-save
  if vim.fn.getbufvar(buf, "&modifiable") ~= 1 then
    return false
  end

  if not vim.api.nvim_buf_is_valid(buf) then
    return false
  end

  if not vim.bo[buf].modifiable then
    return false
  end

  if vim.bo[buf].readonly then
    return false
  end
  -- If a file is rename then nvim would move to a new buffer, this prevent a save being fired when changing file's name
  -- NOTE AI write this
  local name = vim.api.nvim_buf_get_name(buf)
  if name ~= "" and vim.fn.filereadable(name) == 0 then
    return false
  end

  return true
end

return {
  "okuuva/auto-save.nvim",
  version = "^1.0.0", -- see https://devhints.io/semver, alternatively use '*' to use the latest tagged release
  cmd = "ASToggle", -- optional for lazy loading on command
  event = { "InsertLeave", "TextChanged" }, -- optional for lazy loading on trigger events
  opts = {
    -- your config goes here
    -- or just leave it empty :)
    trigger_events = { -- See :h events
      immediate_save = { "FocusLost", "QuitPre", "VimSuspend", "BufLeave" }, -- vim events that trigger an immediate save
      defer_save = { "InsertLeave", "TextChanged", { "User", pattern = "LspEditApplied" } }, -- vim events that trigger a deferred save (saves after `debounce_delay`)
      cancel_deferred_save = { "InsertEnter" }, -- vim events that cancel a pending deferred save
    },
    noautocmd = true,
    debounce_delay = 1000,
    condition = is_modifiable,
  },
}
