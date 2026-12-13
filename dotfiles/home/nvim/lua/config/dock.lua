-- Docks one buffer as a fixed-width panel on the right while the rest of the
-- window keeps navigating. `'winfixbuf'` is what turns an ordinary split into a
-- dock: without it, `:edit` or `:buffer` in the panel would replace its buffer.
-- `'winfixwidth'` keeps the width when other splits open or close.
--
-- A window belongs to exactly one tabpage, so the dock is tracked per tab and
-- never leaks between them.

local M = {}

local docks = {}

local function current_dock()
  local win = docks[vim.api.nvim_get_current_tabpage()]
  if win and vim.api.nvim_win_is_valid(win) then
    return win
  end
  return nil
end

local function dock_width()
  return math.max(40, math.floor(vim.o.columns * 0.35))
end

-- Open `buf` in a new right-hand panel for the current tab, leaving the focus in
-- the window the user was editing in.
local function open(buf)
  local previous = vim.api.nvim_get_current_win()

  vim.cmd("botright vertical split")
  local win = vim.api.nvim_get_current_win()
  docks[vim.api.nvim_get_current_tabpage()] = win

  vim.api.nvim_win_set_buf(win, buf)
  -- Resize before fixing the width, otherwise the resize itself is blocked.
  vim.cmd("vertical resize " .. dock_width())
  vim.wo[win].winfixwidth = true
  vim.wo[win].winfixbuf = true

  vim.api.nvim_set_current_win(previous)
end

function M.toggle()
  local win = current_dock()
  if win then
    vim.api.nvim_win_close(win, false)
    return
  end
  open(vim.api.nvim_get_current_buf())
end

return M
