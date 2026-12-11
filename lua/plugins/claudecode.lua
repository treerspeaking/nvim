return {
  "coder/claudecode.nvim",
  dependencies = { "folke/snacks.nvim" },
  init = function()
    -- Equalize windows whenever the Claude terminal window is shown or hidden.
    -- Plain autocmds instead of Snacks' on_win/on_close: claudecode only opens the
    -- first window through Snacks and re-creates later ones with a native :vsplit,
    -- so those callbacks would fire only once. Snacks sets 'winfixwidth' on the
    -- split, so `wincmd =` leaves Claude at its fixed width and evens out the rest.
    local group = vim.api.nvim_create_augroup("claudecode_equalize", { clear = true })
    local function equalize()
      vim.schedule(function()
        vim.cmd("wincmd =")
      end)
    end
    vim.api.nvim_create_autocmd("BufWinEnter", {
      group = group,
      callback = function(ev)
        -- Scheduled: on the first open the filetype is set after the window appears.
        vim.schedule(function()
          if vim.api.nvim_buf_is_valid(ev.buf) and vim.bo[ev.buf].filetype == "claudecode" then
            vim.cmd("wincmd =")
          end
        end)
      end,
    })
    vim.api.nvim_create_autocmd("WinClosed", {
      group = group,
      callback = function(ev)
        if vim.api.nvim_buf_is_valid(ev.buf) and vim.bo[ev.buf].filetype == "claudecode" then
          equalize()
        end
      end,
    })
  end,
  opts = {
    terminal = {
      -- `split_width_percentage` only accepts fractions in (0, 1). For a fixed
      -- column count, pass it to the Snacks window directly: width >= 1 = columns.
      snacks_win_opts = {
        width = 70,
        keys = {
          -- Snacks' terminal style maps <Esc> as "double escape to normal mode".
          -- Override it so a single <Esc> leaves terminal mode. `expr = false` is
          -- required because the configs are deep-merged and the default sets
          -- `expr = true`.
          term_normal = {
            "<esc>",
            function()
              vim.cmd("stopinsert")
            end,
            mode = "t",
            expr = false,
            desc = "Escape to normal mode",
          },
        },
      },
    },
    diff_opts = {
      -- Otherwise the plugin resizes the terminal to a percentage of the screen
      -- when a diff opens/closes, which would undo the fixed width.
      auto_resize_terminal = false,
    },
  },
  -- `cmd` lets lazy.nvim create command stubs that load the plugin on first use,
  -- so `:ClaudeCode` and friends work on a fresh start. Without it, a keys-only
  -- spec defers loading until a <leader>a* mapping is pressed and the commands
  -- would not exist yet.
  cmd = {
    "ClaudeCode",
    "ClaudeCodeFocus",
    "ClaudeCodeSelectModel",
    "ClaudeCodeAdd",
    "ClaudeCodeSend",
    "ClaudeCodeTreeAdd",
    "ClaudeCodeStatus",
    "ClaudeCodeStart",
    "ClaudeCodeStop",
    "ClaudeCodeOpen",
    "ClaudeCodeClose",
    "ClaudeCodeDiffAccept",
    "ClaudeCodeDiffDeny",
    "ClaudeCodeCloseAllDiffs",
  },
  keys = {
    { "<leader>a", nil, desc = "AI/Claude Code" },
    { "<leader>aa", "<cmd>ClaudeCode<cr>", desc = "Toggle Claude" },
    { "<leader>ad", "<cmd>ClaudeCodeClose<cr>", desc = "Close Claude" },
    { "<leader>af", "<cmd>ClaudeCodeFocus<cr>", desc = "Focus Claude" },
    { "<leader>ar", "<cmd>ClaudeCode --resume<cr>", desc = "Resume Claude" },
    { "<leader>aC", "<cmd>ClaudeCode --continue<cr>", desc = "Continue Claude" },
    { "<leader>am", "<cmd>ClaudeCodeSelectModel<cr>", desc = "Select Claude model" },
    { "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "Add current buffer" },
    { "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "Send to Claude" },
    {
      "<leader>as",
      "<cmd>ClaudeCodeTreeAdd<cr>",
      desc = "Add file",
      ft = { "NvimTree", "neo-tree", "oil", "minifiles", "netrw", "snacks_picker_list" },
    },
    -- Diff management
    -- { "<leader>ada", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept diff" },
    -- { "<leader>add", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Deny diff" },
  },
}
