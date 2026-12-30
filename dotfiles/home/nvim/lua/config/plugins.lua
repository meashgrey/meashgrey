local M = {}

function M.setup()
  -- Open buffers rendered as tabs. Colours come from tokyonight's
  -- bufferline integration; <leader>j/k cycle them (see config/keymaps.lua).
  require("bufferline").setup({
    options = {
      mode = "buffers",
      separator_style = "slant",
      show_buffer_close_icons = false,
      show_close_icon = false,
      diagnostics = "nvim_lsp",
      tab_size = 0,
    },
  })

  require("ibl").setup({
    indent = { char = "│", highlight = "IblIndent" },
    scope = { enabled = true, show_start = false, show_end = false },
    exclude = {
      filetypes = { "help", "terminal", "NvimTree", "Trouble", "dashboard", "alpha" },
    },
  })

  require("gitsigns").setup({
    signs = {
      add = { text = "▎" },
      change = { text = "▎" },
      delete = { text = "▏" },
      topdelete = { text = "▏" },
      changedelete = { text = "▎" },
    },
  })

  require("nvim-tree").setup({
    view = { width = 30, side = "left" },
    renderer = {
      group_empty = true,
      indent_markers = { enable = true },
      icons = { show = { file = true, folder = true, git = true } },
    },
    filters = { dotfiles = false },
    git = { enable = true },
    update_focused_file = { enable = true },
    actions = { open_file = { quit_on_open = false } },
  })

  require("telescope").setup({
    defaults = {
      prompt_prefix = "  ",
      selection_caret = "  ",
      path_display = { "smart" },
      mappings = {
        i = {
          ["<C-j>"] = "move_selection_next",
          ["<C-k>"] = "move_selection_previous",
        },
      },
    },
  })

  local wk = require("which-key")
  wk.setup({ preset = "modern", win = { border = "rounded" } })
  wk.add({
    { "<leader>f", group = "find" },
    { "<leader>b", group = "buffer" },
    { "<leader>h", group = "git hunk" },
    { "<leader>u", group = "ui" },
    { "<leader>c", group = "code" },
    { "<leader>m", group = "render" },
    { "<leader>e", desc = "File tree" },
    { "<leader>t", desc = "Floating terminal" },
    { "<leader>w", desc = "Write" },
    { "<leader>q", desc = "Quit" },
  })
end

return M
