-- A small, plugin-free starting point. Add plugins with vim.pack (built in).
vim.g.mapleader = " "
local o = vim.opt
o.number = true
o.relativenumber = true
o.cursorline = true
o.signcolumn = "yes"
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.smartindent = true
o.ignorecase = true
o.smartcase = true
o.scrolloff = 6
o.undofile = true
o.clipboard = "unnamedplus"   -- share the desktop clipboard
o.termguicolors = true
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<cr>")

-- Tokyo Night colours over the built-in scheme.
vim.cmd.colorscheme("default")
local hi = function(group, spec) vim.api.nvim_set_hl(0, group, spec) end
hi("Normal",       { fg = "#c0caf5", bg = "NONE" })
hi("NormalFloat",  { fg = "#c0caf5", bg = "#16161e" })
hi("CursorLine",   { bg = "#24283b" })
hi("LineNr",       { fg = "#3b4261" })
hi("CursorLineNr", { fg = "#ff9e64", bold = true })
hi("Comment",      { fg = "#565f89", italic = true })
hi("String",       { fg = "#9ece6a" })
hi("Function",     { fg = "#7aa2f7" })
hi("Keyword",      { fg = "#bb9af7" })
hi("Statement",    { fg = "#bb9af7" })
hi("Type",         { fg = "#2ac3de" })
hi("Constant",     { fg = "#ff9e64" })
hi("Identifier",   { fg = "#c0caf5" })
hi("Special",      { fg = "#7dcfff" })
hi("Visual",       { bg = "#283457" })
hi("Search",       { fg = "#1a1b26", bg = "#e0af68" })
hi("StatusLine",   { fg = "#c0caf5", bg = "#24283b" })
hi("Pmenu",        { fg = "#c0caf5", bg = "#16161e" })
hi("PmenuSel",     { bg = "#283457" })
