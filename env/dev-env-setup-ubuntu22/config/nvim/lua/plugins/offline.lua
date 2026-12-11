return {
  { "mason-org/mason.nvim", enabled = false },
  { "mason-org/mason-lspconfig.nvim", enabled = false },
  { "jay-babu/mason-nvim-dap.nvim", enabled = false },
  { "neovim/nvim-lspconfig", opts = { servers = {
    clangd = { mason = false }, lua_ls = { enabled = false },
  } } },
  -- Lua completion avoids an untracked native download at first startup.
  { "saghen/blink.cmp", opts = { fuzzy = { implementation = "lua" } } },
  { "nvim-treesitter/nvim-treesitter", opts = function(_, opts)
    opts.ensure_installed = vim.env.DEV_ENV_BUILD == "1" and { "c", "cpp", "lua", "vim", "vimdoc", "query", "bash", "json", "markdown", "markdown_inline" } or {}
    opts.auto_install = false
  end },
  { "stevearc/conform.nvim", opts = { formatters_by_ft = { c = { "clang_format" }, cpp = { "clang_format" } } } },
}
