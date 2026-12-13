local M = {}

local term_buf
local term_win

local function opts()
  local width = math.max(80, math.floor(vim.o.columns * 0.76))
  local height = math.max(20, math.floor(vim.o.lines * 0.7))
  return {
    relative = "editor",
    anchor = "NW",
    row = math.floor((vim.o.lines - height) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2),
    width = width,
    height = height,
    style = "minimal",
    border = "rounded",
    title = " terminal ",
    title_pos = "center",
  }
end

function M.toggle()
  if term_win and vim.api.nvim_win_is_valid(term_win) then
    vim.api.nvim_win_close(term_win, true)
    term_win = nil
    return
  end

  if not term_buf or not vim.api.nvim_buf_is_valid(term_buf) then
    term_buf = vim.api.nvim_create_buf(false, true)
    vim.bo[term_buf].bufhidden = "hide"
    term_win = vim.api.nvim_open_win(term_buf, true, opts())
    -- termopen() creates the terminal in the current buffer. Do it after the
    -- floating window exists so the shell never takes over the editor buffer.
    vim.fn.termopen({ vim.o.shell })
    vim.keymap.set("t", "<Esc>", [[<C-\><C-n>]], { buffer = term_buf })
    vim.keymap.set("t", "<C-h>", [[<C-\><C-n><C-w>h]], { buffer = term_buf })
    vim.keymap.set("t", "<C-j>", [[<C-\><C-n><C-w>j]], { buffer = term_buf })
    vim.keymap.set("t", "<C-k>", [[<C-\><C-n><C-w>k]], { buffer = term_buf })
    vim.keymap.set("t", "<C-l>", [[<C-\><C-n><C-w>l]], { buffer = term_buf })
  else
    term_win = vim.api.nvim_open_win(term_buf, true, opts())
  end

  vim.cmd.startinsert()
end

function M.setup()
  vim.api.nvim_create_autocmd("VimResized", {
    callback = function()
      if term_win and vim.api.nvim_win_is_valid(term_win) then
        vim.api.nvim_win_set_config(term_win, opts())
      end
    end,
  })
end

return M
