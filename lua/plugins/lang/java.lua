return {
  -- 1. Install and initialize the tree view plugin
  -- {
  --   "g0ne150/java-deps.nvim",
  --   commit = "62da2a20fe86e7468d9de6db94ab3d54717639d1",
  --   lazy = true,
  --   {
  --     "mason-org/mason.nvim",
  --     opts = { ensure_installed = { "vscode-java-dependency" } },
  --   },
  -- },

  {
    "rcasia/neotest-java",
    lazy = true,
    ft = "java",
    dependencies = {
      "mfussenegger/nvim-dap", -- for debugging (optional)
    },
  },
  {
    "oclay1st/gradle.nvim",
    commit = "cba2bac6b37dbc05785e8c625548fc0025564e66",
    cmd = { "Gradle", "GradleExec", "GradleInit", "GradleFavorites" },
    dependencies = {
      "MunifTanjim/nui.nvim",
    },
    opts = {
      gradle_executable = "./gradlew", -- Example: gradle, ./gradlew or a path to Gradle executable
      projects_view = {
        custom_commands = {
          {
            name = "bootRun (dev)",
            description = "Run with the dev profile",
            cmd_args = { "bootRun", "--args=--spring.profiles.active=dev" },
          },
          -- add more entries here, same shape
        },
      },
    }, -- options, see default configuration
    keys = {
      { "<leader>G", desc = "Github+Gradle", mode = { "n", "v" } },
      { "<leader>Gg", "<cmd>Gradle<cr>", desc = "Gradle Projects" },
      { "<leader>Gf", "<cmd>GradleFavorites<cr>", desc = "Gradle Favorite Commands" },
    },
  },
  -- nvim-java handles JDTLS setup separately
  {
    "nvim-java/nvim-java",
    ft = "java",
    config = function()
      -- spring-boot's only inlay hints are for pom.xml, but its empty replies in .java buffers
      -- make Neovim draw jdtls's stale hints after edits ("inlay_hint.lua: Invalid 'col': out of range").
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("spring_boot_no_inlay_hints", { clear = true }),
        callback = function(args)
          local client = vim.lsp.get_client_by_id(args.data.client_id)
          if client and client.name == "spring-boot" then
            client.server_capabilities.inlayHintProvider = nil
          end
        end,
      })
      -- nvim-java reruns its debugger setup (java-dap config_dap) each time jdtls attaches to a
      -- buffer, and that setup calls dap.terminate() if a debug session is running. Stepping into a
      -- JDK or library class opens a new jdt:// buffer, jdtls attaches to it, and the session gets
      -- killed. A class whose buffer is already open doesn't attach again, which is why the next run
      -- got one level deeper. Opening any other Java file mid-debug did the same. So skip that rerun
      -- while a session is running; a :JavaProfile save or switch still reruns it, as before.
      -- This autocmd must be created before require("java").setup(): LspAttach autocmds run in the
      -- order they were created, so this flag is set before nvim-java's autocmd runs.
      local in_lsp_attach = false
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("nvim_java_keep_debug_session", { clear = true }),
        callback = function()
          in_lsp_attach = true
          vim.schedule(function()
            in_lsp_attach = false
          end)
        end,
      })
      require("java").setup()
      local java_dap = require("java-dap")
      local config_dap = java_dap.config_dap
      java_dap.config_dap = function(...)
        if in_lsp_attach and require("dap").session() then
          return
        end
        return config_dap(...)
      end
      vim.lsp.enable("jdtls")
      -- nvim-java adds a "module -> mainClass" debug config per main class each time jdtls attaches
      -- to a buffer, and each time a :JavaProfile is saved or switched, without removing the ones it
      -- added before, so <leader>dc listed every main class once per Java file opened. When nvim-dap
      -- reads the list, keep only the newest copy of each: it carries the current :JavaProfile
      -- arguments. (Doing it at read time, not around nvim-java's config_dap, avoids racing its
      -- async main-class lookup when several Java files open at once.)
      local dap = require("dap")
      local global_configs = dap.providers.configs["dap.global"]
      dap.providers.configs["dap.global"] = function(bufnr)
        local configs = global_configs(bufnr)
        if configs ~= dap.configurations.java then
          return configs
        end
        local function from_nvim_java(config)
          return config.projectName
            and config.mainClass
            and config.name == config.projectName .. " -> " .. config.mainClass
        end
        local newest = {} ---@type table<string, integer>
        for i, config in ipairs(configs) do
          if from_nvim_java(config) then
            newest[config.name] = i
          end
        end
        local unique = {}
        for i, config in ipairs(configs) do
          if not from_nvim_java(config) or newest[config.name] == i then
            table.insert(unique, config)
          end
        end
        dap.configurations.java = unique
        return unique
      end
      -- jdtls only hears about build-file changes through file-change notifications, and Neovim
      -- doesn't send those on Linux. So when a Gradle build file is saved, ask jdtls to re-import
      -- the whole build from its root folder. (Re-importing only the changed module makes jdtls
      -- look for gradlew in the module folder, miss it, and fall back to its built-in Gradle 8.9,
      -- which can't run on Java 25. For the same reason, don't set
      -- java.configuration.updateBuildConfiguration = "automatic": it re-syncs each module that way.)
      -- Files changed outside nvim, e.g. by git pull, aren't covered.
      vim.api.nvim_create_autocmd("BufWritePost", {
        group = vim.api.nvim_create_augroup("jdtls_gradle_build_files", { clear = true }),
        pattern = { "*.gradle", "*.gradle.kts", "gradle.properties" },
        callback = function(args)
          local file = vim.api.nvim_buf_get_name(args.buf)
          for _, client in ipairs(vim.lsp.get_clients({ name = "jdtls" })) do
            if client.root_dir and vim.fs.relpath(client.root_dir, file) then
              for _, name in ipairs({ "settings.gradle", "settings.gradle.kts", "build.gradle", "build.gradle.kts" }) do
                local root_file = vim.fs.joinpath(client.root_dir, name)
                if vim.uv.fs_stat(root_file) then
                  client:notify("java/projectConfigurationUpdate", { uri = vim.uri_from_fname(root_file) })
                  break
                end
              end
            end
          end
        end,
      })
      -- :GradleRun / :GradleDebug: Gradle builds, then the app runs in a terminal or under nvim-java's
      -- debugger (like IntelliJ's Spring Boot setup)
      require("config.gradle_run").setup()
    end,
  },
  {
    "nvim-neotest/neotest",
    dependencies = {
      "nvim-neotest/nvim-nio",
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
    },
  },
}
