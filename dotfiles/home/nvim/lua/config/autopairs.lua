-- Bracket / quote pairing.
--
-- Typing ( [ { ' " ` inserts the closing half and leaves the cursor inside;
-- typing the closer when it is already there steps over it instead of
-- duplicating. <CR> between a pair opens a new line, <BS> on an empty pair
-- removes both halves.
--
-- Templetes/HTML/SQL get treesitter-aware treatment (check_ts): the closer is
-- only added when the parser is in a string/comment/etc. context where it makes
-- sense.
local M = {}

function M.setup()
  local npairs = require("nvim-autopairs")
  npairs.setup({
    check_ts = true,
    ts_config = {
      lua = { "string", "source" },
      javascript = { "string", "template_string" },
      java = false,
    },
    -- Pickers and the file tree are not text buffers; pairing gets in the way
    -- of their own insert handling.
    disable_filetype = {
      "TelescopePrompt",
      "NvimTree",
      "snacks_picker_input",
      "snacks_picker_list",
      "snacks_input",
      "snacks_terminal",
    },
    fast_wrap = {
      map = "<M-e>",
      chars = { "{", "[", "(", '"', "'", "`" },
      pattern = [=[[%'%"%>%]%)%}%,%s,%.%,%]]=],
      end_key = "$",
      keys = "qwertyuiopasdfghjklzxcvbnm",
      check_comma = true,
      highlight = "Search",
      highlight_grey = "Comment",
    },
  })
end

return M
