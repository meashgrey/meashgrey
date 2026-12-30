local M = {}

-- Spell checking is enabled automatically for prose-like buffers. Code buffers
-- keep it off by default; <leader>us toggles the current window either way.
local prose_filetypes = {
  gitcommit = true,
  gitrebase = true,
  help = true,
  latex = true,
  mail = true,
  markdown = true,
  norg = true,
  org = true,
  rst = true,
  tex = true,
  text = true,
  typst = true,
}

function M.setup()
  vim.opt.spelllang = { "en_us" }
  vim.opt.spellsuggest = "best,9"

  vim.api.nvim_create_autocmd({ "FileType", "BufWinEnter" }, {
    callback = function(args)
      if prose_filetypes[vim.bo[args.buf].filetype] then
        vim.wo.spell = true
      end
    end,
  })

  vim.keymap.set("n", "<leader>us", function()
    vim.wo.spell = not vim.wo.spell
    vim.notify("spell " .. (vim.wo.spell and "on" or "off"), vim.log.levels.INFO)
  end, { desc = "Toggle spell check" })
end

return M
