local M = {}

function M.setup()
  local map = vim.keymap.set
  local terminal = require("config.terminal")
  local dock = require("config.dock")
  local builtin = require("telescope.builtin")

  -- Insert-mode escape. `jk` behaves exactly like <Esc>.
  map("i", "jk", "<Esc>", { desc = "Escape to normal mode" })

  map("n", "<leader>e", "<cmd>NvimTreeToggle<cr>", { desc = "Toggle file tree" })
  -- Closing buffers: `bdelete` frees the buffer but keeps the window (showing
  -- the alternate buffer), which is what a tab close usually should do.
  -- If the dock is the last window left, release its window-local
  -- restrictions before buffer/window navigation. Otherwise bufferline fails
  -- with E1513 because 'winfixbuf' is still set.
  map("n", "<leader>bd", function()
    dock.release_if_last()
    vim.cmd("bdelete")
  end, { desc = "Close buffer" })
  map("n", "<leader>bo", function()
    dock.release_if_last()
    vim.cmd("BufferLineCloseOthers")
  end, { desc = "Close other buffers" })
  map("n", "<leader>j", function()
    dock.release_if_last()
    vim.cmd("BufferLineCyclePrev")
  end, { desc = "Previous tab" })
  map("n", "<leader>k", function()
    dock.release_if_last()
    vim.cmd("BufferLineCycleNext")
  end, { desc = "Next tab" })
  map("n", "<leader>t", terminal.toggle, { desc = "Toggle floating terminal" })
  map("n", "<leader>d", dock.toggle, { desc = "Dock buffer on the right" })
  map("n", "<leader>mt", "<cmd>Markview Toggle<cr>", { desc = "Toggle document render" })
  map("n", "<leader>ms", "<cmd>Markview splitToggle<cr>", { desc = "Toggle side-by-side render" })
  map("n", "<leader>mh", "<cmd>Markview HybridToggle<cr>", { desc = "Toggle hybrid render" })
  map("n", "<leader>ff", builtin.find_files, { desc = "Find files" })
  map("n", "<leader>fg", builtin.live_grep, { desc = "Live grep" })
  map("n", "<leader>fb", builtin.buffers, { desc = "Buffers" })
  map("n", "<leader>fh", builtin.help_tags, { desc = "Help tags" })
  map("n", "<leader>fr", builtin.oldfiles, { desc = "Recent files" })
  map("n", "<leader>/", builtin.live_grep, { desc = "Search in project" })
  map("n", "<leader>cf", function() require("config.format").format() end, { desc = "Format buffer" })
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
