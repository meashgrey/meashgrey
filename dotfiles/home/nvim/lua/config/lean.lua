-- Lean 4 support. lean.nvim attaches its own `leanls` LSP config (shipped in
-- the plugin's `lsp/` directory, which Neovim 0.12 reads off the runtimepath)
-- and adds the infoview, goal/term display, and unicode abbreviations.
--
-- The `lean` and `lake` binaries lean.nvim shells out to come from the
-- `lean4` package in neovim.nix's extraPackages (Home Manager puts those on
-- Neovim's PATH only).
local M = {}

function M.setup()
  require("lean").setup({
    -- `<LocalLeader>` is "\" (see config/options.lua); the mappings cover the
    -- infoview, goal/term views, and restart commands.
    mappings = true,
  })
end

return M
