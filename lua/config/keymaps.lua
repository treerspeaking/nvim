-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here
--
-- vim.keymap.del("n", "<C-/>")
-- Remove the default LazyVim terminal toggle mapped to <C-/>
-- pcall(vim.keymap.del, { "n", "t" }, "<c-/>")
-- pcall(vim.keymap.del, { "n", "t" }, "<c-_>")
-- vim.keymap.del({ "n", "i", "v" }, "<F1>")
--
local map = LazyVim.safe_keymap_set
-- vim.keymap.del("n", "<F1>", { silent = true })
vim.keymap.set({ "i", "x" }, "<C-j>", "<Esc>", { desc = "Switch mode to Normal: Ctrl + J" })
vim.keymap.set({ "i" }, "jj", "<Esc>", { desc = "Switch mode to Normal: Ctrl + J" })
-- vim.keymap.set("t", "<C-j>", [[<C-\><C-n>]], { desc = "Switch mode to Normal" })
vim.keymap.set("t", "<Esc>", [[<C-\><C-n>]], { desc = "Exit terminal mode with Escape" })
vim.keymap.set({ "n", "x" }, "d", '"_d', { desc = "Delete (no clipboard)" })
vim.keymap.set({ "n", "x" }, "D", '"_D', { desc = "Delete to line end (no clipboard)" })
vim.keymap.set({ "n", "x" }, ";", "$", { desc = "To End of line" })
vim.keymap.set({ "n", "x" }, "f", "^", { desc = "Jump to first non-blank" })
vim.keymap.set("n", "<C-e>", "<C-e>j", { desc = "Scroll down and move cursor down" })
vim.keymap.set("n", "<C-y>", "<C-y>k", { desc = "Scroll up and move cursor up" })
-- vim.keymap.set("n", "<C-q>", "<C-y>k", { desc = "Scroll up and move cursor up" })
vim.keymap.set("n", "<tab>", "<Nop>", { desc = "disable tab to jump newer cursor position" })
vim.keymap.set("n", "<C-i>", "<C-i>", { desc = "Still allow <C-i> to jump to newer cursor position" })
-- Scroll with Shift + Arrow keys
-- We use pcall(vim.keymap.del, ...) to ensure any existing mappings are removed first if they exist
pcall(vim.keymap.del, "n", "<S-Down>")
pcall(vim.keymap.del, "n", "<S-Up>")
pcall(vim.keymap.del, "i", "<S-Down>")
pcall(vim.keymap.del, "i", "<S-Up>")
pcall(vim.keymap.del, "v", "<S-Down>")
pcall(vim.keymap.del, "v", "<S-Up>")

-- Ctrl-/ toggles comments (many terminals send <C-_> when you press Ctrl-/)
for _, key in ipairs({ "<C-/>", "<C-_>" }) do
  vim.keymap.set("n", key, "gcc", { remap = true, desc = "Toggle comment line" })
  vim.keymap.set("x", key, "gc", { remap = true, desc = "Toggle comment" })
  vim.keymap.set("i", key, "<cmd>normal gcc<cr>", { desc = "Toggle comment line" })
end

-- rebind so that this single character will not be put in clipboard
vim.keymap.set("n", "X", function()
  vim.cmd.normal({ '"_' .. vim.v.count1 .. "X", bang = true })
end, { desc = "Delete character before cursor, like backspace (no clipboard)" })

vim.keymap.set("n", "x", function()
  vim.cmd.normal({ '"_' .. vim.v.count1 .. "x", bang = true })
end, { desc = "Delete character on cursor, like delete (no clipboard)" })

-- Rebind backspace to <C-x>
vim.keymap.set("i", "<C-x>", "<BS>", { desc = "Short cut for backspace" })
vim.keymap.set("n", "<C-x>", function()
  if vim.fn.col(".") > 1 then
    vim.cmd.normal({ '"_' .. vim.v.count1 .. "X", bang = true })
  elseif vim.fn.line(".") > 1 then
    vim.cmd.normal({ "kgJ", bang = true })
  end
end, { desc = "Backspace in normal mode (no clipboard)" })

-- Probly should use these in the default behavior so that shift would be different from non shift but it is fine
-- vim.keymap.set({ "n", "v" }, "<S-Down>", "<C-e>j", { desc = "Scroll down and move cursor down" })
-- vim.keymap.set({ "n", "v" }, "<S-Up>", "<C-y>k", { desc = "Scroll up and move cursor up" })
-- vim.keymap.set("i", "<S-Down>", "<C-o><C-e><C-o>j", { desc = "Scroll down and move cursor down" })
-- vim.keymap.set("i", "<S-Up>", "<C-o><C-y><C-o>k", { desc = "Scroll up and move cursor up" })
--
-- Disable these arrow key to make me good at hjkl
vim.keymap.set({ "n", "v" }, "<S-Down>", "<Nop>", { desc = "Scroll down and move cursor down" })
vim.keymap.set({ "n", "v" }, "<S-Up>", "<Nop>", { desc = "Scroll up and move cursor up" })
vim.keymap.set("i", "<S-Down>", "<Nop>", { desc = "Scroll down and move cursor down" })
vim.keymap.set("i", "<S-Up>", "<Nop>", { desc = "Scroll up and move cursor up" })

vim.keymap.set({ "n", "v", "i" }, "<Up>", "<Nop>", { desc = "Disable Up Arrow key" })
vim.keymap.set({ "n", "v", "i" }, "<Down>", "<Nop>", { desc = "Disable Down Arrow key" })
vim.keymap.set({ "n", "v", "i" }, "<Left>", "<Nop>", { desc = "Disable Left Arrow key" })
vim.keymap.set({ "n", "v", "i" }, "<Right>", "<Nop>", { desc = "Disable Right Arrow key" })

vim.keymap.set("x", "p", '"_dP', { desc = "Paste without replacing clipboard" })
vim.keymap.set({ "n", "x" }, "s", "<Nop>")
-- vim.keymap.set("n", "<C-Down>", "<C-e>j", { desc = "Scroll down and move cursor down" })
-- vim.keymap.set("n", "<C-Up>", "<C-y>k", { desc = "Scroll up and move cursor up" })

-- Optional: Remove the residual visual mode mapping from LazyVim
pcall(vim.keymap.del, "v", "<C-q>")
vim.keymap.set("n", "<C-Q>", function()
  local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")
  vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
end, { desc = "Clear all multicursor" })
-- map("t", "<space>ft", '<Cmd>execute v:count . "ToggleTerm"<CR>', { noremap = true, desc = "Toggle Terminal" })

-- Remove terminal window navigation to allow sending <C-h/j/k/l> to remote-nvim
-- pcall(vim.keymap.del, "t", "<C-h>")
-- pcall(vim.keymap.del, "t", "<C-j>")
-- pcall(vim.keymap.del, "t", "<C-k>")
-- pcall(vim.keymap.del, "t", "<C-l>")
--
-- Disable recording in nvim
vim.keymap.set("n", "q", "<Nop>")

-- Snippetize: turn text fields into Tab-through snippet tabstops (:Snippetize, <leader>S)
-- require("config.snippetize")
