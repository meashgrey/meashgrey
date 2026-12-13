-- Tree-sitter highlighting.
--
-- Neovim 0.12 parses and highlights natively; what it lacks is the compiled
-- grammars. Those are vendored through Nix (neovim.nix's treesitterLanguages),
-- so this module only decides when to start the highlighter. No runtime
-- downloads, no :TSInstall.
--
-- Compared with legacy `:syntax on`, this is what separates function names,
-- parameter names, member access and comments in C/C++ instead of colouring a
-- whole binding with one regex group.

local M = {}

local languages = {
  bash = true,
  c = true,
  cpp = true,
  dart = true,
  go = true,
  html = true,
  json = true,
  latex = true,
  lua = true,
  markdown = true,
  nix = true,
  python = true,
  query = true,
  rust = true,
  toml = true,
  tsx = true,
  typescript = true,
  typst = true,
  vim = true,
  vimdoc = true,
  yaml = true,
}

function M.setup()
  vim.api.nvim_create_autocmd("FileType", {
    callback = function(args)
      local ft = vim.bo[args.buf].filetype
      -- vim.treesitter.language.get_lang maps aliases (tsx/tex/...) that the
      -- built-in runtime may not know about yet.
      local lang = vim.treesitter.language.get_lang(ft) or ft
      if not (languages[lang] or languages[ft]) then
        return
      end
      if not pcall(vim.treesitter.start, args.buf, lang) then
        return
      end
      -- Tree-sitter indentation where the grammar ships an indents query.
      local ok, indents = pcall(vim.treesitter.query.get, lang, "indents")
      if ok and indents then
        vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
      end
    end,
  })
end

return M
