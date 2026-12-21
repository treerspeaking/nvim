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

      -- LSP results inside a JDK or library class (gr, gd, gI, ... on Java code) come from jdtls as
      -- jdt:// URIs, which nvim-java opens as decompiled buffers. Telescope printed those URIs whole,
      -- and their long query pushed the line number and the code off the right edge of the list.
      -- Show the class name instead, e.g. java.util.concurrent.ThreadPoolExecutor. (Telescope skips
      -- path_display for URIs, so this can't be done there.)
      local tutils = require("telescope.utils")
      local transform_path = tutils.transform_path
      tutils.transform_path = function(o, path)
        local package, class = (path or ""):match("^jdt://contents/[^/]+/([^/?]+)/([^/?]+)%.class")
        if package then
          return package .. "." .. class, {}
        end
        return transform_path(o, path)
      end
      -- Telescope's preview of LSP, quickfix and diagnostic results only reads files on disk, so for
      -- a jdt:// URI (or any other non-file URI) it stayed empty. Fill it from the URI's buffer:
      -- loading that buffer runs the plugin that serves the URI (nvim-java's decompiler for jdt://).
      opts.defaults.qflist_previewer = function(popts)
        local previewer = require("telescope.previewers").vim_buffer_qflist.new(popts)
        local preview_fn = previewer.preview_fn
        local ns = vim.api.nvim_create_namespace("telescope.previewers")
        previewer.preview_fn = function(self, entry, status)
          preview_fn(self, entry, status)
          local name = require("telescope.from_entry").path(entry, false, false)
          if
            not (name and name:match("^%a[%w+.-]*://") and not name:match("^file:"))
            or (entry.bufnr and vim.api.nvim_buf_is_valid(entry.bufnr) and vim.bo[entry.bufnr].buftype ~= "")
          then
            return -- Telescope previewed it
          end
          local preview = self.state.bufnr
          if vim.b[preview].uri_preview ~= name then
            local buf = vim.fn.bufadd(name)
            pcall(vim.fn.bufload, buf)
            vim.api.nvim_buf_set_lines(preview, 0, -1, false, vim.api.nvim_buf_get_lines(buf, 0, -1, false))
            require("telescope.previewers.utils").highlighter(preview, vim.bo[buf].filetype)
            vim.b[preview].uri_preview = name
          end
          -- Telescope shows a new preview buffer in the window on the next tick, so jump after that
          vim.schedule(function()
            if not vim.api.nvim_buf_is_valid(preview) then
              return
            end
            vim.api.nvim_buf_clear_namespace(preview, ns, 0, -1)
            local win = self.state.winid
            if (entry.lnum or 0) < 1 or not (win and vim.api.nvim_win_is_valid(win)) then
              return
            end
            pcall(vim.hl.range, preview, ns, "TelescopePreviewLine", { entry.lnum - 1, 0 }, { entry.lnum - 1, -1 })
            if vim.api.nvim_win_get_buf(win) == preview then
              pcall(vim.api.nvim_win_set_cursor, win, { entry.lnum, 0 })
              vim.api.nvim_win_call(win, function()
                vim.cmd("normal! zz")
              end)
            end
          end)
        end
        return previewer
      end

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
