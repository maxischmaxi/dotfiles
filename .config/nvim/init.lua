-- Max's neovim config, split by topic.
-- Order matters: options before pack (mapleader has to be set before the
-- plugins load), lsp depends on blink.cmp.

-- bytecode cache for every require(), ~12ms off the start
vim.loader.enable()

require("config.options")
require("config.pack")

require("config.keymaps")
require("config.autocmds")

require("config.ui")
require("config.explorer")
require("config.editing")
require("config.telescope")
require("config.treesitter")
require("config.git")
require("config.format")
require("config.lsp")
require("config.dap")
