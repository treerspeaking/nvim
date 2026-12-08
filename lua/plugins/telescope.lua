return {
  {
    "nvim-telescope/telescope.nvim",
    keys = {
      -- { "<leader>sg", LazyVim.pick("live_grep", { root = false }), desc = "Grep (cwd)" },
      -- { "<leader>sG", LazyVim.pick("live_grep"), desc = "Grep (Root Dir)" },
      {
        "<leader>sg",
        function()
          require("telescope").extensions.live_grep_args.live_grep_args()
        end,
        desc = "Grep with Args (cwd)",
      },
      {
        "<leader>sG",
        function()
          require("telescope").extensions.live_grep_args.live_grep_args({ cwd = LazyVim.root() })
        end,
        desc = "Grep with Args (Root Dir)",
      },
    },
  },
  {
    "nvim-telescope/telescope.nvim",
    dependencies = {
      {
        "nvim-telescope/telescope-live-grep-args.nvim",
        -- This will not install any breaking changes.
        version = "^1.1.0",
      },
    },
    config = function(_, opts)
      local telescope = require("telescope")

      -- LazyVim passes its default configuration via 'opts'
      opts.defaults = opts.defaults or {}
      opts.defaults.vimgrep_arguments = opts.defaults.vimgrep_arguments
        or {
          "rg",
          "--color=never",
          "--no-heading",
          "--with-filename",
          "--line-number",
          "--column",
          "--smart-case",
        }

      local ignore_globs = { "*.lock", "node_modules/", "build/", "*.min.js", "*.class", "*.png", "*.svg", "*.jpg" }
      local ignore_args = {}
      for _, g in ipairs(ignore_globs) do
        vim.list_extend(ignore_args, { "--iglob", "!" .. g })
      end

      -- grep (<leader>sg / sG / fl)
      -- Append --ignore-case to force non-case sensitive search by default
      table.insert(opts.defaults.vimgrep_arguments, "--ignore-case")
      vim.list_extend(opts.defaults.vimgrep_arguments, ignore_args)

      -- find files (<leader>ff / fF)
      opts.pickers = opts.pickers or {}
      opts.pickers.find_files = opts.pickers.find_files or {}
      opts.pickers.find_files.find_command =
        vim.list_extend({ "rg", "--files", "--color", "never", "-g", "!.git" }, ignore_args)

      -- We merge or extend that configuration here
      telescope.setup(opts)

      -- Load the extension after setup
      telescope.load_extension("live_grep_args")
    end,
    keys = {
      {
        "<leader>fl",
        function()
          require("telescope").extensions.live_grep_args.live_grep_args()
        end,
        desc = "Find Live Grep with Args",
      },
    },
  },
  -- {
  --   "nvim-telescope/telescope-frecency.nvim",
  --   -- install the latest stable version
  --   version = "*",
  --   config = function()
  --     require("telescope").load_extension("frecency")
  --   end,
  --   keys = {
  --     {
  --       "<leader>fr",
  --       "<cmd>Telescope frecency<cr>",
  --       desc = "Telescope Frecency",
  --     },
  --   },
  -- },
}
