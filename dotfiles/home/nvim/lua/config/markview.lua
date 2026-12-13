-- In-buffer document rendering for Markdown and Typst via markview.nvim.
--
-- This handles the *text* chrome: headings, lists, tables, code blocks,
-- quotes and hidden markers. Math is deliberately left to snacks.image
-- (config/snacks.lua), which renders real typeset equations as inline images
-- through the Kitty graphics protocol instead of approximating them with
-- unicode symbols.
local M = {}

function M.setup()
  require("markview").setup({
    preview = {
      enable = true,
      enable_hybrid_mode = true,
      filetypes = { "markdown", "quarto", "rmd", "typst" },
      -- Preview is active in normal/insert/operator-pending/command modes.
      modes = { "n", "i", "no", "c" },
      -- Hybrid in every one of those modes. A mode must also appear in
      -- `modes` for its hybrid entry to take effect.
      hybrid_modes = { "n", "i", "no", "c" },
      -- Clear lines (not whole syntax nodes) around the cursor, so a table or
      -- a long list only exposes the line being edited instead of collapsing
      -- entirely.
      linewise_hybrid_mode = true,
      edit_range = { 0, 0 },
    },
    -- LaTeX math is rendered by snacks.image as an image. Disabling markview's
    -- renderer avoids two plugins concealing the same $...$ span.
    latex = {
      enable = false,
    },
    -- Same for Typst: keep headings/lists/code from markview, but let
    -- snacks.image own math.
    typst = {
      math_blocks = { enable = false },
      math_spans = { enable = false },
    },
  })
end

return M
