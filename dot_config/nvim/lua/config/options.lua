-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

vim.g.mapleader = ","
vim.g.maplocalleader = ","

vim.opt.relativenumber = false
vim.g.lazyvim_picker = "fzf"

-- Allow trusted project-local config (.nvim.lua); Neovim prompts before running it
vim.o.exrc = true
