-- Language servers for the languages this machine actually works in:
-- Rust, Lua, Nix, TypeScript, Dart, Go, C/C++ via clice, and Markdown / Typst /
-- LaTeX via marksman / tinymist / texlab. Lean 4 is configured separately in
-- config/lean.lua (lean.nvim owns `leanls`).
--
-- Neovim 0.12 owns the client lifecycle (`vim.lsp.config` / `vim.lsp.enable`),
-- and nvim-lspconfig ships the per-server defaults in its `lsp/` directory,
-- which Neovim reads straight off the runtimepath. The binaries themselves come
-- from the Nix profile (see neovim.nix `extraPackages`), so nothing is fetched
-- at runtime the way mason.nvim would.

local M = {}

local servers = {
  "rust_analyzer",
  "lua_ls",
  "nixd",
  "ts_ls",
  "dartls",
  "gopls",
  "clice",
  "marksman",
  "tinymist",
  "texlab",
}

function M.setup()
  -- Overrides on top of nvim-lspconfig's defaults, only where they matter here.
  vim.lsp.config("lua_ls", {
    settings = {
      Lua = {
        runtime = { version = "LuaJIT" },
        workspace = { checkThirdParty = false },
        diagnostics = { globals = { "vim" } },
        telemetry = { enable = false },
      },
    },
  })

  vim.lsp.config("nixd", {
    settings = {
      nixd = {
        -- nixd already evaluates every NixOS module for option completion
        -- (its default `--nixos-options-expr`), and `import <nixpkgs> {}` for
        -- package names, so only the formatter needs pointing at Nix.
        formatting = { command = { "nixfmt" } },
      },
    },
  })

  vim.lsp.enable(servers)

  vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(args)
      local client = vim.lsp.get_client_by_id(args.data.client_id)
      if client == nil then
        return
      end

      -- Completion is handled by blink.cmp (see config/completion.lua).

      local map = function(lhs, rhs, desc)
        vim.keymap.set("n", lhs, rhs, { buffer = args.buf, desc = desc })
      end

      map("gd", vim.lsp.buf.definition, "Definition")
      map("gD", vim.lsp.buf.declaration, "Declaration")
      map("gi", vim.lsp.buf.implementation, "Implementation")
      map("gy", vim.lsp.buf.type_definition, "Type definition")
      map("gr", vim.lsp.buf.references, "References")
      map("K", vim.lsp.buf.hover, "Hover")
      map("<leader>cr", vim.lsp.buf.rename, "Rename symbol")
      map("<leader>ca", vim.lsp.buf.code_action, "Code action")
      map("<leader>cf", function()
        vim.lsp.buf.format({ async = true })
      end, "Format buffer")
      map("<leader>cd", vim.diagnostic.open_float, "Line diagnostics")
    end,
  })

  vim.diagnostic.config({
    severity_sort = true,
    float = { border = "rounded", source = true },
  })
end

return M
