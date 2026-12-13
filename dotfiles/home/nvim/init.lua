-- Bootstraps a modular Neovim configuration. Each module owns one concern:
-- options, theme, statusline, plugins, terminal, and keymaps.

require("config.options")
require("config.plugins").setup()
require("config.theme").setup()
require("config.terminal").setup()
require("config.keymaps").setup()
