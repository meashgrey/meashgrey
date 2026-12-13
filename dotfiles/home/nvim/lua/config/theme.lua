local M = {}

local theme_path = vim.fn.expand("~/.local/share/color-schemes/DankMatugen.colors")
local theme_dir = vim.fn.fnamemodify(theme_path, ":h")

local fallback = {
  bg = "#0b0d17",
  surface = "#151a2e",
  fg = "#d7e0ff",
  muted = "#7f8bb5",
  accent = "#b4c5ff",
  link = "#7dd3fc",
  positive = "#9ece6a",
  negative = "#ff7a93",
  neutral = "#c099ff",
  visited = "#c099ff",
  border = "#2a2f4a",
}

local function parse_colors(path)
  local out = {}
  local section
  local file = io.open(path, "r")
  if not file then
    return nil
  end
  for line in file:lines() do
    local header = line:match("^%[([^%]]+)%]$")
    if header then
      section = header
    elseif section then
      local key, value = line:match("^([%w_]+)=(.*)$")
      if key and value then
        local r, g, b = value:match("^(%d+),(%d+),(%d+)$")
        if r then
          out[section .. "." .. key] = string.format(
            "#%02x%02x%02x",
            tonumber(r),
            tonumber(g),
            tonumber(b)
          )
        end
      end
    end
  end
  file:close()
  if not next(out) then
    return nil
  end
  return out
end

local function pick(colors, keys, fallback_value)
  for _, key in ipairs(keys) do
    if colors[key] then
      return colors[key]
    end
  end
  return fallback_value
end

local function read_palette()
  local c = parse_colors(theme_path)
  if not c then
    return fallback
  end
  local view = "Colors:View."
  local win = "Colors:Window."
  return {
    bg = pick(c, { view .. "BackgroundNormal", win .. "BackgroundNormal" }, fallback.bg),
    surface = pick(c, { view .. "BackgroundAlternate", win .. "BackgroundAlternate" }, fallback.surface),
    fg = pick(c, { view .. "ForegroundNormal", win .. "ForegroundNormal" }, fallback.fg),
    muted = pick(c, { view .. "ForegroundInactive", win .. "ForegroundInactive" }, fallback.muted),
    accent = pick(c, { view .. "DecorationFocus", win .. "DecorationFocus" }, fallback.accent),
    link = pick(c, { view .. "ForegroundLink" }, fallback.link),
    positive = pick(c, { view .. "ForegroundPositive" }, fallback.positive),
    negative = pick(c, { view .. "ForegroundNegative" }, fallback.negative),
    neutral = pick(c, { view .. "ForegroundNeutral" }, fallback.neutral),
    visited = pick(c, { view .. "ForegroundVisited" }, fallback.visited),
    border = pick(c, { view .. "BackgroundAlternate", win .. "BackgroundAlternate" }, fallback.border),
  }
end

local function strip_italics()
  for _, name in ipairs(vim.fn.getcompletion("", "highlight")) do
    local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
    if ok and hl.italic then
      hl.italic = false
      pcall(vim.api.nvim_set_hl, 0, name, hl)
    end
  end
end

local function apply(p)
  require("tokyonight").setup({
    style = "night",
    transparent = true,
    terminal_colors = true,
    styles = {
      comments = { italic = false },
      keywords = { bold = true },
      functions = { bold = true },
      variables = {},
      sidebars = "transparent",
      floats = "transparent",
    },
    on_colors = function(c)
      c.bg = p.bg
      c.bg_dark = p.bg
      c.bg_float = p.bg
      c.bg_sidebar = p.bg
      c.bg_statusline = p.bg
      c.fg = p.fg
      c.comment = p.muted
      c.blue = p.accent
      c.cyan = p.link
      c.purple = p.visited
      c.magenta = p.neutral
      c.green = p.positive
      c.orange = p.link
      c.red = p.negative
    end,
    on_highlights = function(hl)
      hl.CursorLine = { bg = p.surface }
      hl.LineNr = { fg = p.muted }
      hl.CursorLineNr = { fg = p.accent, bold = true }
      hl.WinSeparator = { fg = p.border }
      hl.FloatBorder = { fg = p.border, bg = "NONE" }
      hl.NormalFloat = { bg = "NONE" }
      hl.Pmenu = { bg = p.surface, fg = p.fg }
      hl.PmenuSel = { bg = p.accent, fg = p.bg, bold = true }
      hl.Comment = { fg = p.muted }
      hl.Keyword = { fg = p.accent, bold = true }
      hl.Function = { fg = p.link }
      hl.String = { fg = p.positive }
      hl.Number = { fg = p.link }
      hl.Type = { fg = p.visited }
      hl.Constant = { fg = p.neutral }
      hl["@keyword"] = { fg = p.accent, bold = true }
      hl["@function"] = { fg = p.link }
      hl["@string"] = { fg = p.positive }
      hl["@type"] = { fg = p.visited }
      hl["@comment"] = { fg = p.muted }
      hl["@comment.documentation"] = { fg = p.muted }
      hl["@markup.italic"] = { italic = false }
    end,
  })
  vim.cmd.colorscheme("tokyonight-night")
  strip_italics()
  vim.api.nvim_set_hl(0, "IblIndent", { fg = p.border })
  vim.api.nvim_set_hl(0, "IblScope", { fg = p.accent })
  require("config.statusline").setup(p)
end

function M.setup()
  apply(read_palette())

  if vim.uv and vim.uv.new_fs_event and vim.uv.fs_stat(theme_dir) then
    local event = vim.uv.new_fs_event()
    local pending = false
    M._event = event
    event:start(theme_dir, {}, function(_, filename)
      if filename ~= "DankMatugen.colors" or pending then
        return
      end
      pending = true
      vim.defer_fn(function()
        pending = false
        apply(read_palette())
      end, 250)
    end)
  end
end

return M
