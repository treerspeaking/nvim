-- Gradle builds, then the app starts on its own: the same split IntelliJ uses for Spring Boot run
-- configurations.
--
--   :GradleRun    pick a main class, build it with Gradle, start it in a toggleterm terminal
--                 (no debugger). Running the same main class again stops the old run first.
--   :GradleDebug  the same, but started through nvim-java with the debugger attached, so breakpoints work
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

    -- prompt_single: show the picker even when jdtls finds a single main class. nvim-java's default
    -- is to pick it silently, which hides it when jdtls has lost the others (e.g. a broken index).
    -- Could disable this later to stop prompting when building a single project
    local main = ui.select("Select the main class (module -> mainClass)", mains, function(item)
      return item.name
    end, { prompt_single = true })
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

-- The :GradleRun terminal of each main class, so a second run replaces the first (and frees its port)
local run_terminals = {}

---Start the app in a toggleterm terminal, without the debugger
---@param main { name: string, mainClass: string }
---@param root string project root, the working directory
---@param java string the java executable
---@param classpath string
---@param vm_args string as typed in :JavaProfile, split by the shell
---@param prog_args string as typed in :JavaProfile, split by the shell
local function run_in_terminal(main, root, java, classpath, vm_args, prog_args)
  -- The classpath goes in a java @argfile, as IntelliJ's "shorten command line" does: a Spring Boot
  -- classpath can be longer than Linux allows for the single argument the shell command is.
  local argfile = vim.fn.tempname()
  local quoted = classpath:gsub("\\", "\\\\"):gsub('"', '\\"')
  vim.fn.writefile({ '-cp "' .. quoted .. '"' }, argfile)

  local cmd = table.concat({
    vim.fn.shellescape(java),
    vm_args,
    vim.fn.shellescape("@" .. argfile),
    vim.fn.shellescape(main.mainClass),
    prog_args,
  }, " ")

  local previous = run_terminals[main.name]
  if previous then
    previous:shutdown() -- deletes its buffer, which stops the app if it's still running
  end

  local term = require("toggleterm.terminal").Terminal:new({
    cmd = cmd,
    dir = root,
    display_name = "Run: " .. main.name,
    close_on_exit = false, -- keep the output, and a crash's stack trace, after the app stops
  })
  run_terminals[main.name] = term
  term:open()

  local function is_current()
    return run_terminals[main.name] == term
  end

  -- toggleterm forgets a terminal when its process exits (its own TermClose autocmd), even with
  -- close_on_exit = false: the window stays, but :ToggleTerm (<leader>ty) no longer hides or shows
  -- it. Put the finished run back in toggleterm's list, so it toggles like the other terminals.
  vim.api.nvim_create_autocmd("TermClose", {
    buffer = term.bufnr,
    once = true,
    callback = function()
      vim.schedule(function()
        if is_current() and vim.api.nvim_buf_is_loaded(term.bufnr) then
          ---@diagnostic disable-next-line: invisible -- toggleterm has no public way to re-register
          term:__add()
          vim.b[term.bufnr].toggle_number = term.id
        end
      end)
    end,
  })

  -- Once its buffer is gone (:bd, or a key pressed in the finished terminal), take it out of the list
  -- again: toggling a terminal with no buffer would start the app again.
  vim.api.nvim_create_autocmd("BufUnload", {
    buffer = term.bufnr,
    once = true,
    callback = function()
      vim.schedule(function()
        if is_current() then
          run_terminals[main.name] = nil
          term:shutdown()
        end
      end)
    end,
  })
end
--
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

        if not debug then
          run_in_terminal(main, root, java, classpath, vm_args, prog_args)
          return
        end

        -- With mainClass, projectName, classPaths, modulePaths and javaExec all set, nvim-java uses
        -- them as given instead of asking jdtls, so the app runs from Gradle's build/ folders.
        -- cwd is the project root, the working directory IntelliJ uses too.
        require("dap").run({
          type = "java",
          request = "launch",
          name = "Debug (Gradle build): " .. main.name,
          projectName = main.projectName,
          mainClass = main.mainClass,
          javaExec = java,
          classPaths = vim.split(classpath, ":", { trimempty = true }),
          modulePaths = {},
          vmArgs = vm_args,
          args = prog_args,
          cwd = root,
        })
      end)
    end)
  end)
end

function M.setup()
  vim.api.nvim_create_user_command("GradleRun", function()
    launch(false)
  end, { desc = "Build the app with Gradle, run it in a terminal" })

  vim.api.nvim_create_user_command("GradleDebug", function()
    launch(true)
  end, { desc = "Build the app with Gradle, debug it with nvim-java" })
end

return M
