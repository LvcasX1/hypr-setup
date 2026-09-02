return {
  "nvim-telescope/telescope.nvim",
  dependencies = {
    "nvim-lua/plenary.nvim",
    {
      "nvim-telescope/telescope-fzf-native.nvim",
      build = "make",
    },
  },
  config = function(_, opts)
    local telescope = require("telescope")
    telescope.setup(opts)
    pcall(telescope.load_extension, "fzf")
  end,
  keys = {
    -- Replace snacks picker keybindings with telescope
    {
      "<leader>fb",
      function()
        require("telescope.builtin").buffers()
      end,
      desc = "Buffers",
    },
    {
      "<leader>fc",
      function()
        require("telescope.builtin").find_files({ cwd = vim.fn.stdpath("config") })
      end,
      desc = "Find Config File",
    },
    {
      "<leader>ff",
      function()
        require("telescope.builtin").find_files()
      end,
      desc = "Find Files",
    },
    {
      "<leader>fg",
      function()
        require("telescope.builtin").live_grep()
      end,
      desc = "Live Grep",
    },
    {
      "<leader>fp",
      function()
        require("telescope.builtin").find_files({ cwd = require("lazy.core.config").options.root })
      end,
      desc = "Find Plugin File",
    },
    {
      "<leader>fr",
      function()
        require("telescope.builtin").oldfiles()
      end,
      desc = "Recent",
    },
  },
  opts = {
    defaults = {
      file_ignore_patterns = {
        "node_modules",
        ".git/",
        "%.lock",
        "%.min%.js",
        "%.min%.css",
        "dist/",
        "build/",
        "%.png",
        "%.jpg",
        "%.jpeg",
        "%.gif",
        "%.ico",
        "%.woff",
        "%.woff2",
        "%.ttf",
        "%.eot",
      },
      -- Preview settings to prevent crashes
      preview = {
        filesize_limit = 0.1, -- 100KB limit
        timeout = 250,
        treesitter = false, -- Disable treesitter in previews
      },
      -- Truncate long lines in previews
      vimgrep_arguments = {
        "rg",
        "--color=never",
        "--no-heading",
        "--with-filename",
        "--line-number",
        "--column",
        "--smart-case",
        "--max-columns=150", -- Truncate lines > 150 chars
        "--hidden",
        "--no-ignore-vcs",
        "--glob=!**/.git/*",
        "--glob=!**/node_modules/*",
        "--glob=!**/dist/*",
        "--glob=!**/build/*",
        "--glob=!**/.venv/*",
        "--glob=!**/venv/*",
        "--glob=!**/__pycache__/*",
        "--glob=!**/.next/*",
        "--glob=!**/target/*",
      },
      layout_strategy = "horizontal",
      layout_config = {
        horizontal = {
          prompt_position = "top",
          preview_width = 0.55,
          results_width = 0.8,
        },
        vertical = { mirror = false },
        width = 0.87,
        height = 0.80,
        preview_cutoff = 120,
      },
      sorting_strategy = "ascending",
      winblend = 0,
    },
    pickers = {
      find_files = {
        hidden = true,
        -- Use fd with size limit; --hidden shows dotfiles (.env etc),
        -- --no-ignore-vcs surfaces gitignored files like .env
        find_command = {
          "fd",
          "--type", "f",
          "--strip-cwd-prefix",
          "--hidden",
          "--no-ignore-vcs",
          "--size", "-1m",
          "--exclude", ".git",
          "--exclude", "node_modules",
          "--exclude", "dist",
          "--exclude", "build",
          "--exclude", ".venv",
          "--exclude", "venv",
          "--exclude", "__pycache__",
          "--exclude", ".next",
          "--exclude", "target",
        },
      },
      live_grep = {
        debounce = 100,
      },
    },
    extensions = {
      fzf = {
        fuzzy = true,
        override_generic_sorter = true,
        override_file_sorter = true,
        case_mode = "smart_case",
      },
    },
  },
}
