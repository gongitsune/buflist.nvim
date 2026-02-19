local M = {}

M.defaults = {
  width  = 80,
  height = 20,
  border = "rounded",
  icons = {
    modified = "●",
    diagnostic = {
      error = "✗",
      warn  = "⚠",
      info  = "ℹ",
      hint  = "󰌶",
    },
  },
  -- Keymaps inside the popup (each value is a key or a list of keys)
  keymaps = {
    open   = { "<CR>" },
    delete = { "d" },
    quit   = { "q", "<Esc>" },
  },
}

M.options = {}

function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", M.defaults, opts or {})
end

return M
