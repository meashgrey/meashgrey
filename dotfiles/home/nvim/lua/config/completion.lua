-- Completion front-end.
--
-- Neovim ships `vim.lsp.completion`, but it has no fuzzy matching, no path or
-- buffer sources, and no Tab handling. blink.cmp covers all three, which is what
-- "smart completion" means in practice here.
--
-- Preset 'super-tab': Tab accepts the selected item (or walks through a snippet
-- placeholder), <C-n>/<C-p> and <Up>/<Down> move the selection, <C-e> cancels,
-- <C-space> shows the menu on demand.
local M = {}

function M.setup()
  local blink = require("blink.cmp")
  blink.setup({
    keymap = { preset = "super-tab" },
    appearance = { nerd_font_variant = "mono" },
    sources = {
      default = { "lsp", "path", "buffer" },
    },
    completion = {
      documentation = { auto_show = true, auto_show_delay_ms = 200 },
      ghost_text = { enabled = true },
    },
  })
end

return M
