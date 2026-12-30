local M = {}

function M.setup()
  -- Neovide-inspired cursor smear. It is intentionally kept separate from
  -- mini.animate's scroll animation: wheel/touchpad scrolling must stay native.
  require("smear_cursor").setup({
    smear_between_buffers = true,
    smear_between_neighbor_lines = true,
    scroll_buffer_space = true,
    legacy_computing_symbols_support = true,
    smear_insert_mode = true,
    stiffness = 0.7,
    trailing_stiffness = 0.5,
    damping = 0.9,
    time_interval = 10,
  })

  -- Window motion only. Scroll and cursor are handled elsewhere (native scroll
  -- and smear-cursor respectively).
  require("mini.animate").setup({
    cursor = { enable = false },
    scroll = { enable = false },
    resize = { enable = true },
    open = { enable = true },
    close = { enable = true },
  })
end

return M
