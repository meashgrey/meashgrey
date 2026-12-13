local M = {}

function M.setup()
  local map = vim.keymap.set
  local terminal = require("config.terminal")
  local builtin = require("telescope.builtin")

  -- Insert-mode escape. `jk` behaves exactly like <Esc>.
  map("i", "jk", "<Esc>", { desc = "Escape to normal mode" })

  map("n", "<leader>e", "<cmd>NvimTreeToggle<cr>", { desc = "Toggle file tree" })
  map("n", "<leader>t", terminal.toggle, { desc = "Toggle floating terminal" })
  map("n", "<leader>ff", builtin.find_files, { desc = "Find files" })
  map("n", "<leader>fg", builtin.live_grep, { desc = "Live grep" })
  map("n", "<leader>fb", builtin.buffers, { desc = "Buffers" })
  map("n", "<leader>fh", builtin.help_tags, { desc = "Help tags" })
  map("n", "<leader>fr", builtin.oldfiles, { desc = "Recent files" })
  map("n", "<leader>/", builtin.live_grep, { desc = "Search in project" })
  map("n", "<leader>w", "<cmd>w<cr>", { desc = "Write" })
  map("n", "<leader>q", "<cmd>q<cr>", { desc = "Quit" })
  map("n", "<C-h>", "<C-w>h", { desc = "Window left" })
  map("n", "<C-j>", "<C-w>j", { desc = "Window down" })
  map("n", "<C-k>", "<C-w>k", { desc = "Window up" })
  map("n", "<C-l>", "<C-w>l", { desc = "Window right" })
  map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search" })
  map("n", "]c", function() require("gitsigns").nav_hunk("next") end, { desc = "Next hunk" })
  map("n", "[c", function() require("gitsigns").nav_hunk("prev") end, { desc = "Previous hunk" })
  map("n", "<leader>hs", function() require("gitsigns").stage_hunk() end, { desc = "Stage hunk" })
  map("n", "<leader>hr", function() require("gitsigns").reset_hunk() end, { desc = "Reset hunk" })
  map("n", "<leader>hp", function() require("gitsigns").preview_hunk() end, { desc = "Preview hunk" })
end

return M
