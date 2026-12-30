-- Docks one buffer as a fixed-width panel on the right while the rest of the
-- window keeps navigating. `'winfixbuf'` is what turns an ordinary split into a
-- dock: without it, `:edit` or `:buffer` in the panel would replace its buffer.
-- `'winfixwidth'` keeps the width when other splits open or close.
--
-- A window belongs to exactly one tabpage, so the dock is tracked per tab and
-- never leaks between them.

local M = {}

local docks = {}

local function release(win)
  if vim.api.nvim_win_is_valid(win) then
    vim.wo[win].winfixbuf = false
    vim.wo[win].winfixwidth = false
  end
  for tab, tracked in pairs(docks) do
    if tracked == win then
      docks[tab] = nil
    end
  end
end

local function current_dock()
  local tab = vim.api.nvim_get_current_tabpage()
  local win = docks[tab]
  if win and vim.api.nvim_win_is_valid(win) then
    return win, tab
  end
  docks[tab] = nil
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

-- Clear dock-only window options if the editing window was closed and the
-- dock is now the only window in its tab. Safe to call from navigation keys.
function M.release_if_last()
  for tab, win in pairs(docks) do
    if not vim.api.nvim_tabpage_is_valid(tab) or not vim.api.nvim_win_is_valid(win) then
      docks[tab] = nil
    elseif #vim.api.nvim_tabpage_list_wins(tab) <= 1 then
      release(win)
    end
  end
end

function M.toggle()
  local win, tab = current_dock()
  if win then
    -- If the dock is the only window left, closing it would quit Neovim.
    -- Turn it back into a normal window instead of throwing E444.
    if #vim.api.nvim_tabpage_list_wins(tab) <= 1 then
      release(win)
      return
    end
    vim.api.nvim_win_close(win, false)
    docks[tab] = nil
    return
  end
  open(vim.api.nvim_get_current_buf())
end

-- A dock can become the last window if the user closes the editing window or
-- runs :only while focused in the dock. Release the window-local restrictions
-- so normal buffer navigation works again.
vim.api.nvim_create_autocmd("WinClosed", {
  callback = function(args)
    local closed = tonumber(args.match)
    for tab, win in pairs(docks) do
      if win == closed then
        docks[tab] = nil
      end
    end

    for tab, win in pairs(docks) do
      if not vim.api.nvim_tabpage_is_valid(tab) or not vim.api.nvim_win_is_valid(win) then
        docks[tab] = nil
      elseif #vim.api.nvim_tabpage_list_wins(tab) <= 1 then
        release(win)
      end
    end
  end,
})

return M
