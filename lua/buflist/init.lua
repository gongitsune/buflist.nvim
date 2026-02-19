--- buflist.nvim – oil.nvim-like buffer manager with frecency sorting.
---
--- Quick start:
---   require("buflist").setup()
---   vim.keymap.set("n", "<leader>b", require("buflist").open)

local M = {}

--- Configure buflist.
---@param opts table|nil  Override default options (see config.lua).
function M.setup(opts)
  require("buflist.config").setup(opts)

  -- Track every buffer visit for frecency scoring.
  local group = vim.api.nvim_create_augroup("BuflistFrecency", { clear = true })
  vim.api.nvim_create_autocmd("BufEnter", {
    group    = group,
    callback = function(args)
      local b = args.buf
      if vim.api.nvim_buf_is_valid(b) and vim.bo[b].buflisted then
        require("buflist.frecency").record(b)
      end
    end,
  })
end

--- Open the buflist floating window.
function M.open()
  require("buflist.ui").open()
end

return M
