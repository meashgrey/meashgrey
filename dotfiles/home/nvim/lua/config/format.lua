local M = {}

local formatters_by_ft = {
  lua = { "stylua" },
  nix = { "nixfmt" },
  rust = { "rustfmt" },

  javascript = { "prettier" },
  javascriptreact = { "prettier" },
  typescript = { "prettier" },
  typescriptreact = { "prettier" },
  vue = { "prettier" },
  svelte = { "prettier" },
  json = { "prettier" },
  jsonc = { "prettier" },
  yaml = { "prettier" },
  html = { "prettier" },
  css = { "prettier" },
  scss = { "prettier" },
  less = { "prettier" },
  markdown = { "prettier" },

  python = { "ruff_format" },
  go = { "gofumpt" },
  sh = { "shfmt" },
  bash = { "shfmt" },
  zsh = { "shfmt" },
  c = { "clang_format" },
  cpp = { "clang_format" },
  cuda = { "clang_format" },
  objc = { "clang_format" },
  objcpp = { "clang_format" },
  dart = { "dart_format" },
  typst = { "typstyle" },
  toml = { "taplo" },
}

local function should_format(bufnr)
  if vim.bo[bufnr].buftype ~= "" then
    return false
  end
  local name = vim.api.nvim_buf_get_name(bufnr)
  if name == "" then
    return true
  end
  local size = vim.fn.getfsize(name)
  -- Avoid formatting generated/vendor-sized files by default.
  return size < 1024 * 1024
end

function M.setup()
  require("conform").setup({
    formatters_by_ft = formatters_by_ft,
    format_on_save = function(bufnr)
      if not should_format(bufnr) then
        return nil
      end
      return {
        timeout_ms = 1000,
        lsp_format = "fallback",
      }
    end,
  })
end

function M.format()
  require("conform").format({
    async = true,
    lsp_format = "fallback",
    timeout_ms = 1000,
  })
end

return M
