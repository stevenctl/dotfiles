vim.g.mapleader = " "
vim.opt.scrolloff = 20
vim.opt.number = true
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.shiftwidth = 2
vim.opt.undofile = true
vim.opt.signcolumn = "yes:1"
vim.opt.clipboard="unnamedplus"
-- Over SSH, yank/paste through the local terminal (OSC 52)
if vim.env.SSH_TTY then
  vim.g.clipboard = "osc52"
end
vim.opt.conceallevel = 0
vim.opt.wrap = false
vim.opt.relativenumber = true
vim.opt.smarttab = true
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.smartindent = true
vim.opt.cmdheight = 0

vim.opt.laststatus = 3

vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldlevelstart = 99 -- start with all folds open

-- Powershell on Windows
if string.find(vim.loop.os_uname().sysname, "Windows") then
  vim.opt.shell = vim.fn.executable "pwsh" and "pwsh" or "powershell"
  vim.opt.shellcmdflag = "-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -Command [Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.Encoding]::UTF8;"
  vim.opt.shellredir = "-RedirectStandardOutput %s -NoNewWindow -Wait"
  vim.opt.shellpipe = "2>&1 | Out-File -Encoding UTF8 %s; exit $LastExitCode"
  vim.opt.shellquote = ""
  vim.opt.shellxquote = ""
end

