return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        qmlls = {
          cmd = { "/usr/lib/qt6/bin/qmlls", "-E" },
          filetypes = { "qml", "qmljs" },
          -- Prevent mason from attempting to install qmlls over the system Qt6 binary
          mason = false,
        },
      },
    },
  },
}
