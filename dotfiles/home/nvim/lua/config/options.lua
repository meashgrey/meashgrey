local opt = vim.opt

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

opt.termguicolors = true
opt.number = true
opt.relativenumber = false
opt.cursorline = true
opt.signcolumn = "yes:1"
opt.wrap = false
opt.scrolloff = 8
opt.sidescrolloff = 8
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.softtabstop = 2
opt.smartindent = true
opt.autoindent = true
opt.ignorecase = true
opt.smartcase = true
opt.incsearch = true
opt.hlsearch = true
opt.mouse = "a"
opt.clipboard = "unnamedplus"
opt.undofile = true
opt.swapfile = false
opt.backup = false
opt.writebackup = false
opt.updatetime = 250
opt.timeoutlen = 350
opt.splitright = true
opt.splitbelow = true
opt.laststatus = 3
opt.showmode = false
opt.ruler = false
opt.winborder = "rounded"
opt.pumheight = 10
opt.completeopt = "menuone,noselect"
opt.fillchars = { eob = " ", fold = " ", vert = "│", diff = "╱" }

-- Visible whitespace. Tabs render as a small arrow padded to the next tabstop;
-- spaces (including trailing ones via `trail`) as a middle dot. Toggle the
-- whole thing with :set list! .
opt.list = true
opt.listchars = {
  space = "·",
  tab = "→ ",
  trail = "·",
  nbsp = "␣",
  extends = "›",
  precedes = "‹",
}
