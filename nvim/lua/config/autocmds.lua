-- Auto-check for file changes when gaining focus, entering buffer, or after idle
vim.api.nvim_create_autocmd({"FocusGained", "BufEnter", "CursorHold"}, {
  pattern = "*",
  command = "checktime"
})

-- Terminal windows inherit the global editor chrome (list/listchars, number column),
-- which looks wrong for a shell/tmux buffer. Turn it off for terminals.
vim.api.nvim_create_autocmd("TermOpen", {
  pattern = "*",
  callback = function()
    vim.opt_local.list = false
    vim.opt_local.number = false
    vim.opt_local.relativenumber = false
  end,
})

-- Show images from programs running in :terminal (e.g. Claude Code) when Neovim runs in kitty.
-- Neovim drops kitty image data, so pass it on to kitty ourselves.
if vim.env.KITTY_WINDOW_ID and vim.api.nvim_ui_send then
  vim.env.CLAUDE_CODE_FORCE_TERMINAL_IMAGES = "1"
  vim.api.nvim_create_autocmd("TermRequest", {
    group = vim.api.nvim_create_augroup("kitty_images_in_terminal", { clear = true }),
    callback = function(ev)
      local seq = ev.data.sequence
      if not vim.startswith(seq, "\27_G") or seq:match("^\27_G[^;]*a=q") then return end
      seq = seq .. "\27\\"
      if vim.env.TMUX then
        seq = "\27Ptmux;" .. seq:gsub("\27", "\27\27") .. "\27\\"
      end
      vim.api.nvim_ui_send(seq)
    end,
  })
end
