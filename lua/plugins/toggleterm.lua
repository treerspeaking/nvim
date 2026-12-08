return {
  "akinsho/toggleterm.nvim",
  version = "*",
  event = "VeryLazy",
  opts = {
    auto_scroll = false,
    on_open = function(term)
      if term.direction == "horizontal" or term.direction == "vertical" then
        vim.schedule(function()
          vim.cmd("wincmd =")
        end)
      end
    end,
    on_close = function(term)
      if term.direction == "horizontal" or term.direction == "vertical" then
        vim.schedule(function()
          vim.cmd("wincmd =")
        end)
      end
    end,
  },
  config = function(_, opts)
    require("toggleterm").setup(opts)
    local which_key = require("which-key")
    which_key.add({
      {
        "<leader>ty",
        '<Cmd>execute v:count . "ToggleTerm"<CR>',
        desc = "Toggle Terminal",
        icon = { icon = "", color = "green" },
        mode = "n",
        noremap = true,
      },
    })
    vim.keymap.set("t", "<C-h>", [[<Cmd>wincmd h<CR>]], { noremap = true, desc = "Move to left window" })
    vim.keymap.set("t", "<C-j>", [[<Cmd>wincmd j<CR>]], { noremap = true, desc = "Move to down window" })
    vim.keymap.set("t", "<C-k>", [[<Cmd>wincmd k<CR>]], { noremap = true, desc = "Move to up window" })
    vim.keymap.set("t", "<C-l>", [[<Cmd>wincmd l<CR>]], { noremap = true, desc = "Move to right window" })
    -- vim.keymap.set(
    --   "t",
    --   "<space>ft",
    --   '<Cmd>execute v:count . "ToggleTerm"<CR>',
    --   { noremap = true, desc = "Toggle Terminal" }
    -- )
    --    vim.keymap.set(
    --      { "n", "t" },
    --      "<C-_>",
    --      "<Cmd>execute v:count . 'ToggleTerm'<CR>",
    --      { noremap = true, desc = "Toggle Terminal" }
    --    )
  end,
}
--
--return {}
