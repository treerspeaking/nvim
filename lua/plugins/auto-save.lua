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
  init = function()
    -- this notify the lsp that the file was changed ye i should probly learn how lazyvim manage it event and toggle off the autoformat
    -- noautocmd = true skips BufWritePost, which is what Neovim uses to send textDocument/didSave.
    -- Without it jdtls thinks the file is stale and refuses to rename ("out of sync with file system").
    vim.api.nvim_create_autocmd("User", {
      group = vim.api.nvim_create_augroup("auto_save_lsp_did_save", { clear = true }),
      pattern = "AutoSaveWritePost",
      callback = function(args)
        local buf = args.data.saved_buffer
        -- still modified means the write failed, so there is nothing to report
        if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].modified then
          return
        end
        for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
          local save = vim.tbl_get(client.server_capabilities, "textDocumentSync", "save")
          if save then
            local include_text = type(save) == "table" and save.includeText
            client:notify("textDocument/didSave", {
              textDocument = { uri = vim.uri.from_buf(buf) },
              text = include_text and table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, true), "\n") .. "\n" or nil,
            })
          end
        end
      end,
    })
  end,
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
