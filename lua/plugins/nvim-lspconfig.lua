return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        ["*"] = {
      -- stylua: ignore
      keys = {
        { "gai", function () vim.lsp.buf.incoming_calls() end, desc = "C[a]lls Incoming", has = "callHierarchy/incomingCalls" },
        { "gao", function() vim.lsp.buf.outgoing_calls() end, desc = "C[a]lls Outgoing", has = "callHierarchy/outgoingCalls" },
      },                                                                                                                                                                                                                                                                                                                                                                },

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
