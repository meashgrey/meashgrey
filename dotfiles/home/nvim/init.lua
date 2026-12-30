-- Bootstraps a modular Neovim configuration. Each module owns one concern:
-- options, theme, statusline, plugins, terminal, LSP, and keymaps.

require("config.options")
require("config.spell").setup()
require("config.plugins").setup()
require("config.theme").setup()
require("config.animate").setup()
require("config.treesitter").setup()
require("config.autopairs").setup()
require("config.snacks").setup()
require("config.markview").setup()
require("config.terminal").setup()
require("config.lsp").setup()
require("config.lean").setup()
require("config.completion").setup()
require("config.format").setup()
require("config.keymaps").setup()
