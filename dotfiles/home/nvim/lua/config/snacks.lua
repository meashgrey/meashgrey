-- snacks.image: real typeset math and document images rendered inline in the
-- buffer through the Kitty graphics protocol (Ghostty/Kitty).
--
-- Conversions:
--   * LaTeX math (markdown `$...$`, .tex inline/display math) -> pdflatex ->
--     PDF -> ImageMagick (with Ghostscript) -> PNG
--   * Typst math (`.typ` $...$ / math blocks) -> typst -> PDF -> PNG
-- The binaries come from neovim.nix's extraPackages.
local M = {}

function M.setup()
  -- snacks uses `vim.treesitter.language.get_lang(filetype)` and only attaches
  -- when that language has an `images.scm` query. Neovim maps `tex` to a parser
  -- named `tex`, but the grammar (and snacks' latex query) is `latex`.
  vim.treesitter.language.register("latex", "tex")
  vim.treesitter.language.register("latex", "plaintex")

  require("snacks").setup({
    image = {
      enabled = true,
      doc = {
        enabled = true,
        -- `inline` needs unicode placeholder support; Ghostty advertises it.
        -- `float` is the fallback when it does not.
        inline = true,
        float = true,
        conceal = function(_, type)
          return type == "math"
        end,
      },
      math = {
        enabled = true,
        latex = {
          -- Snapshots are shown at roughly terminal text size instead of the
          -- standalone default.
          font_size = "normalsize",
        },
        typst = {
          tpl = [[
            #set page(width: auto, height: auto, margin: (x: 2pt, y: 2pt))
            #show math.equation.where(block: false): set text(top-edge: "bounds", bottom-edge: "bounds")
            #set text(size: 10pt, fill: rgb("${color}"))
            ${header}
            ${content}]],
        },
      },
      convert = {
        magick = {
          -- Render at 2x the display resolution. ImageMagick records the DPI in
          -- the PNG, and snacks divides by it, so the equation sits at the same
          -- size on screen while staying sharp on HiDPI output.
          math = { "-density", "288", "{src}[{page}]", "-trim" },
        },
      },
    },
  })

  -- Important: snacks only hides an image under the cursor when the current
  -- mode is listed in 'concealcursor', and it re-renders (i.e. shows) images on
  -- every refresh. Rather than racing event order, replace its per-instance
  -- conceal/update hooks so the cursor line is always raw while the image is
  -- hidden, no matter what triggered the redraw.
  local fts = {
    markdown = true,
    ["markdown.mdx"] = true,
    quarto = true,
    rmd = true,
    typst = true,
    tex = true,
    plaintex = true,
  }

  local inline = require("snacks.image.inline")
  local instances = {}

  local new_inline = inline.new
  inline.new = function(buf)
    local self = new_inline(buf)
    instances[buf] = self
    return self
  end

  local function on_cursor_line(img, line)
    local range = img.opts.range
    return img.opts.type == "math" and range ~= nil and line >= range[1] and line <= range[3]
  end

  function inline:conceal()
    local line = vim.fn.line(".")
    local current = vim.api.nvim_get_current_buf() == self.buf
    for _, img in pairs(self.imgs) do
      if current and on_cursor_line(img, line) then
        img:hide()
      else
        img:show()
      end
    end
  end

  local update = inline.update
  inline.update = function(self)
    update(self)
    self:conceal()
  end

  local function apply(buf)
    if not vim.api.nvim_buf_is_valid(buf) or not fts[vim.bo[buf].filetype] then
      return
    end
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      vim.wo[win].concealcursor = "nvic"
    end
    if vim.api.nvim_get_current_buf() == buf and instances[buf] then
      instances[buf]:conceal()
    end
  end

  vim.api.nvim_create_autocmd(
    {
      "FileType",
      "BufWinEnter",
      "WinEnter",
      "WinScrolled",
      "ModeChanged",
      "CursorMoved",
      "CursorMovedI",
      "CursorHold",
      "CursorHoldI",
      "TextChanged",
      "TextChangedI",
    },
    {
      group = vim.api.nvim_create_augroup("config.snacks.concealcursor", { clear = true }),
      callback = function(args)
        apply(args.buf)
        -- Attachments and conversions finish asynchronously; re-apply once the
        -- event loop has drained so late placements obey the cursor line too.
        vim.schedule(function()
          apply(args.buf)
        end)
      end,
    }
  )
end

return M
