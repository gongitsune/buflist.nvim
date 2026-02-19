-- Register the :Buflist user command.
-- setup() is intentionally NOT called here; users must call
-- require("buflist").setup() in their config so options can be passed.
vim.api.nvim_create_user_command("Buflist", function()
  require("buflist").open()
end, { desc = "Open buflist buffer manager" })
