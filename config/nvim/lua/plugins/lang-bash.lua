return {
  -- Configure bashls LSP server
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        bashls = {
          filetypes = { "sh", "bash", "zsh" },
        },
      },
    },
  },

  -- Ensure bash tools are installed via Mason
  {
    "mason-org/mason.nvim",
    opts = {
      ensure_installed = {
        "bash-language-server", -- LSP
        "shellcheck",            -- linter
        "shfmt",                 -- formatter
      },
    },
  },
}
