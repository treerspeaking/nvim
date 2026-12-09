return {
  {
    "nvim-lualine/lualine.nvim",
    optional = true,
    opts = function(_, opts)
      if not vim.g.trouble_lualine then
        table.insert(opts.sections.lualine_c, { "navic", color_correction = "dynamic" })
      end
      table.insert(opts.sections.lualine_x, 1, {
        "venv-selector",
        cond = function()
          return vim.bo.filetype == "python"
        end,
      })
      -- opts.log_level = "trace"
    end,
  },
  -- {
  --   "nvim-lualine/lualine.nvim",
  --   optional = true,
  --   event = "VeryLazy",
  --   opts = function(_, opts)
  --     local icons = {
  --       Error = { " ", "DiagnosticError" },
  --       Inactive = { " ", "MsgArea" },
  --       Warning = { " ", "DiagnosticWarn" },
  --       Normal = { LazyVim.config.icons.kinds.Copilot, "Special" },
  --     }
  --     table.insert(opts.sections.lualine_x, 2, {
  --       function()
  --         local status = require("sidekick.status").get()
  --         return status and vim.tbl_get(icons, status.kind, 1)
  --       end,
  --       cond = function()
  --         return require("sidekick.status").get() ~= nil
  --       end,
  --       color = function()
  --         local status = require("sidekick.status").get()
  --         local hl = status and (status.busy and "DiagnosticWarn" or vim.tbl_get(icons, status.kind, 2))
  --         return { fg = Snacks.util.color(hl) }
  --       end,
  --     })
  --
  --     table.insert(opts.sections.lualine_x, 2, {
  --       function()
  --         local status = require("sidekick.status").cli()
  --         return " " .. (#status > 1 and #status or "")
  --       end,
  --       cond = function()
  --         return #require("sidekick.status").cli() > 0
  --       end,
  --       color = function()
  --         return { fg = Snacks.util.color("Special") }
  --       end,
  --     })
  --   end,
  -- },
}
