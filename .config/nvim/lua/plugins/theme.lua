return {
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    opts = {
      style = "storm",
      transparent = true,
      styles = {
        sidebars = "transparent",
        floats = "transparent",
      },
      -- Muted, low-glare borders and separators matching the obsidian desktop tone
      on_highlights = function(hl, c)
        hl.FloatBorder = { fg = c.dark3, bg = "NONE" }
        hl.NormalFloat = { fg = c.fg, bg = "NONE" }
        hl.WinSeparator = { fg = c.dark3 }
        hl.CursorLineNr = { fg = c.blue, bold = true }
      end,
    },
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "tokyonight",
    },
  },
}
