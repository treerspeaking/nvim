return {
  {
    "stevearc/conform.nvim",
    opts = function(_, opts)
      opts.formatters = opts.formatters or {}
      opts.formatters.sqlfluff = vim.tbl_deep_extend("force", opts.formatters.sqlfluff or {}, {
        args = { "format", "--dialect=postgres", "-" },
        require_cwd = false,
      })
    end,
  },
}
