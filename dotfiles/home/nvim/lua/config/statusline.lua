local M = {}

local function theme(p)
  return {
    normal = {
      a = { bg = p.accent, fg = p.bg, gui = "bold" },
      b = { bg = p.surface, fg = p.accent },
      c = { bg = "NONE", fg = p.fg },
    },
    insert = {
      a = { bg = p.positive, fg = p.bg, gui = "bold" },
      b = { bg = p.surface, fg = p.positive },
      c = { bg = "NONE", fg = p.fg },
    },
    visual = {
      a = { bg = p.neutral, fg = p.bg, gui = "bold" },
      b = { bg = p.surface, fg = p.neutral },
      c = { bg = "NONE", fg = p.fg },
    },
    replace = {
      a = { bg = p.negative, fg = p.bg, gui = "bold" },
      b = { bg = p.surface, fg = p.negative },
      c = { bg = "NONE", fg = p.fg },
    },
    command = {
      a = { bg = p.link, fg = p.bg, gui = "bold" },
      b = { bg = p.surface, fg = p.link },
      c = { bg = "NONE", fg = p.fg },
    },
    terminal = {
      a = { bg = p.visited, fg = p.bg, gui = "bold" },
      b = { bg = p.surface, fg = p.visited },
      c = { bg = "NONE", fg = p.fg },
    },
    inactive = {
      a = { bg = p.surface, fg = p.muted },
      b = { bg = p.surface, fg = p.muted },
      c = { bg = "NONE", fg = p.muted },
    },
  }
end

local sections = {
  lualine_a = { { "mode", fmt = function(s) return " " .. s .. " " end } },
  lualine_b = {
    { "branch", icon = "" },
    { "diff", symbols = { added = " ", modified = " ", removed = " " } },
  },
  lualine_c = {
    { "filename", path = 1, symbols = { modified = " ●", readonly = " ", unnamed = "[No Name]" } },
  },
  lualine_x = { "diagnostics", "lsp_status", "filetype" },
  lualine_y = {
    {
      "progress",
      -- Must escape the percent sign: the value is spliced into the
      -- 'statusline' option, where a bare `%` is an E539 error and makes the
      -- whole statusline fail to apply.
      fmt = function()
        return string.format("%d%%%%", math.floor(100 * vim.fn.line(".") / vim.fn.line("$")))
      end,
    },
  },
  lualine_z = { { "location", fmt = function() return "%l:%c" end } },
}

function M.setup(p)
  require("lualine").setup({
    options = {
      theme = theme(p),
      globalstatus = true,
      section_separators = { left = "", right = "" },
      component_separators = { left = "│", right = "│" },
      disabled_filetypes = { statusline = { "dashboard", "alpha", "starter" } },
    },
    sections = sections,
  })
end

return M
