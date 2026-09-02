return {
  {
    "folke/snacks.nvim",
    -- Snacks explorer is enabled (uses <leader>e keybinding)
    -- Snacks picker keybindings are disabled (replaced by telescope)
    opts = {
      -- Enable input for file creation/rename in explorer
      input = { enabled = true },
      picker = {
        sources = {
          explorer = {
            -- Always show hidden files (files starting with .)
            hidden = true,
            ignored = true,
            hide_dot_files = false,
            layout = {
              hidden = { "input" },
            },
          },
        },
      },
    },
    keys = {
      { "<leader>fb", false },
      { "<leader>fc", false },
      { "<leader>ff", false },
      { "<leader>fg", false },
      { "<leader>fp", false },
      { "<leader>fr", false },
    },
  },
}
