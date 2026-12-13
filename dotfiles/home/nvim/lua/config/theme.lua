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

-- Blend two #rrggbb colours. Used to derive a border that stays visible:
-- KDE's BackgroundAlternate is often one or two steps away from the window
-- background, which makes float borders effectively invisible.
local function mix(a, b, t)
  local ar, ag, ab = a:match("^#(%x%x)(%x%x)(%x%x)$")
  local br, bg, bb = b:match("^#(%x%x)(%x%x)(%x%x)$")
  if not (ar and br) then
    return a
  end
  local function blend(x, y)
    return math.floor(tonumber(x, 16) + (tonumber(y, 16) - tonumber(x, 16)) * t + 0.5)
  end
  return string.format("#%02x%02x%02x", blend(ar, br), blend(ag, bg), blend(ab, bb))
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

-- The KDE palette carries a single accent hue, so copying its raw Foreground*
-- values into every syntax role collapses them into identical pastels
-- (PreProc, Function, String and Number were all #f4b7b9 before). Keep
-- tokyonight's proven syntax palette and only nudge it toward the wallpaper
-- accent, which preserves relative hue separation.

local function apply(p)
  -- Border tones are derived from the foreground, not BackgroundAlternate,
  -- which on KDE palettes is nearly identical to the window background.
  local border_visible = mix(p.bg, p.muted, 0.45)
  local border_subtle = mix(p.bg, p.muted, 0.25)

  -- The KDE palette carries a single accent hue, so copying its raw
  -- Foreground* values into every syntax role collapses them into identical
  -- pastels (PreProc, Function, String and Number were all #f4b7b9 before).
  -- Keep tokyonight's proven syntax palette and only nudge it toward the
  -- wallpaper accent, which preserves relative hue separation.
  local syntax = {
    comment = mix(p.muted, p.bg, 0.50),
  }
  local tinted = {}
  local syn = {}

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
      c.comment = syntax.comment
      c.red = p.negative
      -- Tint the syntax hues toward the accent without flattening them.
      for _, key in ipairs({ "blue", "cyan", "purple", "magenta", "green", "orange", "yellow", "teal" }) do
        if c[key] then
          c[key] = mix(c[key], p.accent, 0.18)
        end
      end
      tinted = c
      syn = {
        orange = c.orange,
        yellow = c.yellow,
        cyan = c.cyan,
        purple = c.purple,
        green = c.green,
        blue = c.blue,
        magenta = c.magenta,
      }
    end,
    on_highlights = function(hl)
      hl.CursorLine = { bg = p.surface }
      hl.LineNr = { fg = p.muted }
      hl.CursorLineNr = { fg = p.accent, bold = true }
      hl.WinSeparator = { fg = border_subtle }
      hl.FloatBorder = { fg = border_visible, bg = "NONE" }
      hl.FloatTitle = { fg = p.accent, bg = "NONE", bold = true }
      hl.NormalFloat = { bg = "NONE" }
      hl.Pmenu = { bg = p.surface, fg = p.fg }
      hl.PmenuSel = { bg = p.accent, fg = p.bg, bold = true }
      hl.Comment = { fg = syntax.comment }
      hl.Todo = { fg = p.bg, bg = p.accent, bold = true }
      -- Legacy Programming groups. Without these, :syntax on often collapses
      -- several families onto the same tokyonight value (Keyword took PreProc's
      -- colour, Identifier took Statement's, Constant took Number's).
      hl.Keyword = { fg = tinted.purple, bold = true }
      hl.Statement = { fg = tinted.purple }
      hl.Identifier = { fg = p.fg }
      hl.Constant = { fg = syn.cyan }
      hl.Number = { fg = syn.orange }
      hl.Float = { fg = syn.orange }
      hl.Boolean = { fg = syn.magenta }
      hl.Delimiter = { fg = mix(p.fg, p.bg, 0.25) }
      hl["@comment"] = { fg = syntax.comment }
      hl["@number"] = { fg = syn.orange }
      hl["@number.float"] = { fg = syn.orange }
      hl["@boolean"] = { fg = syn.magenta }
      hl["@constant"] = { fg = syn.yellow }
      hl["@constant.builtin"] = { fg = syn.yellow }
      hl["@keyword.import"] = { fg = syn.magenta }
      hl["@function.macro"] = { fg = mix(syn.blue, p.bg, 0.30) }
      hl["@variable.parameter"] = { fg = mix(syn.yellow, p.fg, 0.40) }
      hl["@comment.documentation"] = { fg = syntax.comment }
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
