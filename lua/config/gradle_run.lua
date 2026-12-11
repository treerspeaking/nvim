-- Gradle builds, nvim-java runs: the same split IntelliJ uses for Spring Boot run configurations.
--
--   :GradleRun    pick a main class, build it with Gradle, start it through nvim-java (no debugger)
--   :GradleDebug  the same, with the debugger attached, so breakpoints work
--
-- The app runs from Gradle's build/ folders (javac, -parameters, Lombok), not jdtls's bin/ folders.
-- VM and program arguments come from that main class's active nvim-java profile (:JavaProfile),
-- so -Dspring.profiles.active=dev keeps working.
-- The Gradle side is lang_config/java/nvim-launch-info.gradle, passed as an init script.
local M = {}

local init_script = vim.fs.joinpath(vim.fn.stdpath("config"), "lang_config", "java", "nvim-launch-info.gradle")

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "Gradle run" })
end

---The Gradle task that builds a jdtls project and prints how to launch it:
---":api:nvimLaunchInfo" for the module api, ":nvimLaunchInfo" for the root project
---@param root string
---@param project_name string
---@return string
local function launch_info_task(root, project_name)
  for _, build_file in ipairs({ "build.gradle", "build.gradle.kts" }) do
    if vim.uv.fs_stat(vim.fs.joinpath(root, project_name, build_file)) then
      return ":" .. project_name .. ":nvimLaunchInfo"
    end
  end
  return ":nvimLaunchInfo"
end

---VM and program arguments from the active nvim-java profile of a main class
---@param config_name string nvim-java's "module -> mainClass" name
---@return string vm_args
---@return string prog_args
local function profile_args(config_name)
  local ok, profile = pcall(require("java.api.profile_config").get_active_profile, config_name)
  if ok and profile then
    return profile.vm_args or "", profile.prog_args or ""
  end
  return "", ""
end

---Ask for a main class, from the same list :JavaRunnerRunMain shows (jdtls finds them)
---@param on_pick fun(main: { name: string, projectName: string, mainClass: string })
local function pick_main(on_pick)
  if #vim.lsp.get_clients({ name = "jdtls" }) == 0 then
    notify("jdtls is not running: open a Java file of the project first", vim.log.levels.WARN)
    return
  end

  require("async.runner")(function()
    local DapSetup = require("java-dap.setup")
    local lsp_utils = require("java-core.utils.lsp")
    local ui = require("java.ui.utils")

    local mains = DapSetup(lsp_utils.get_jdtls()):get_dap_config()
    if not mains or #mains == 0 then
      vim.schedule(function()
        notify("jdtls found no main class in this project", vim.log.levels.WARN)
      end)
      return
    end

    local main = ui.select("Select the main class (module -> mainClass)", mains, function(item)
      return item.name
    end)
    if main then
      vim.schedule(function()
        on_pick(main)
      end)
    end
  end)
    .catch(function(err)
      vim.schedule(function()
        notify(tostring(err), vim.log.levels.ERROR)
      end)
    end)
    .run()
end

---@param debug boolean attach the debugger
local function launch(debug)
  pick_main(function(main)
    local root = vim.fs.root(0, "gradlew") or vim.fn.getcwd()
    local gradlew = vim.fs.joinpath(root, "gradlew")
    if vim.fn.executable(gradlew) ~= 1 then
      notify("No executable gradlew in " .. root, vim.log.levels.ERROR)
      return
    end

    local cmd = { gradlew, "-q", "--init-script", init_script, launch_info_task(root, main.projectName) }
    notify("Building " .. main.projectName .. " with Gradle...")

    vim.system(cmd, { cwd = root, text = true }, function(result)
      vim.schedule(function()
        if result.code ~= 0 then
          local output = result.stderr ~= "" and result.stderr or result.stdout
          notify("Gradle build failed:\n" .. vim.trim(output), vim.log.levels.ERROR)
          return
        end

        local java = result.stdout:match("NVIM_JAVA=([^\n]+)")
        local classpath = result.stdout:match("NVIM_CP=([^\n]*)")
        if not java or not classpath then
          notify("Gradle did not print the launch info:\n" .. result.stdout, vim.log.levels.ERROR)
          return
        end

        local vm_args, prog_args = profile_args(main.name)

        -- With mainClass, projectName, classPaths, modulePaths and javaExec all set, nvim-java uses
        -- them as given instead of asking jdtls, so the app runs from Gradle's build/ folders.
        -- cwd is the project root, the working directory IntelliJ uses too.
        require("dap").run({
          type = "java",
          request = "launch",
          name = (debug and "Debug" or "Run") .. " (Gradle build): " .. main.name,
          projectName = main.projectName,
          mainClass = main.mainClass,
          javaExec = java,
          classPaths = vim.split(classpath, ":", { trimempty = true }),
          modulePaths = {},
          vmArgs = vm_args,
          args = prog_args,
          cwd = root,
          noDebug = not debug,
        })
      end)
    end)
  end)
end

function M.setup()
  vim.api.nvim_create_user_command("GradleRun", function()
    launch(false)
  end, { desc = "Build the app with Gradle, run it with nvim-java" })

  vim.api.nvim_create_user_command("GradleDebug", function()
    launch(true)
  end, { desc = "Build the app with Gradle, debug it with nvim-java" })
end

return M
