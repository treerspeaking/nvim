return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        ["*"] = {
      -- stylua: ignore
      keys = {
        { "gci", function () vim.lsp.buf.incoming_calls() end, desc = "[C]alls Incoming", has = "callHierarchy/incomingCalls" },
        { "gco", function() vim.lsp.buf.outgoing_calls() end, desc = "[C]alls Outgoing", has = "callHierarchy/outgoingCalls" },
      },                                                                                                                                                                                                                                                                                                                                                                                                },

        lemminx = {}, -- For XML
        -- roslyn = {
        --   settings = {
        --     ["csharp|metadata_as_source"] = {
        --       dotnet_enable_decompilation = true,
        --     },
        --   },
        -- },
        -- omnisharp = {
        --   settings = {
        --     RoslynExtensionsOptions = {
        --       EnableDecompilationSupport = true,
        --     },
        --   },
        -- },
      },
    },
  },
}
