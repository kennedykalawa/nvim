-- Disable legacy netrw in favor of oil.nvim and snacks explorer
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- line numbers
vim.opt.nu = true
vim.opt.relativenumber = true

-- indentation
vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.smartindent = true
vim.opt.wrap = false

-- Prefer the conventions of the language being edited over one global width.
local indent_group = vim.api.nvim_create_augroup("ktec_filetype_indent", { clear = true })
vim.api.nvim_create_autocmd("FileType", {
    group = indent_group,
    pattern = { "lua", "javascript", "javascriptreact", "typescript", "typescriptreact", "json", "jsonc", "yaml", "html", "css", "scss", "svelte" },
    callback = function()
        vim.opt_local.expandtab = true
        vim.opt_local.tabstop = 2
        vim.opt_local.softtabstop = 2
        vim.opt_local.shiftwidth = 2
    end,
})
vim.api.nvim_create_autocmd("FileType", {
    group = indent_group,
    pattern = { "go", "make" },
    callback = function()
        vim.opt_local.expandtab = false
        vim.opt_local.tabstop = 4
        vim.opt_local.softtabstop = 4
        vim.opt_local.shiftwidth = 4
    end,
})

-- Hard wrap ONLY for markdown and text
vim.api.nvim_create_autocmd("FileType", {
    pattern = { "markdown", "text" },
    callback = function()
        vim.opt_local.textwidth = 80
        vim.opt_local.formatoptions:append("t")
        vim.opt_local.wrap = true
        vim.opt_local.linebreak = true
    end,
})

-- Git commits: spell check & standard 72 wrap with 50/72 guide
vim.api.nvim_create_autocmd("FileType", {
    pattern = "gitcommit",
    callback = function()
        vim.opt_local.spell = true
        vim.opt_local.textwidth = 72
        vim.opt_local.colorcolumn = "50,72"
        vim.opt_local.wrap = true
        vim.opt_local.linebreak = true
    end,
})

-- backup and undo
vim.opt.swapfile = false
vim.opt.backup = false
local undo_dir = os.getenv("HOME") .. "/.vim/undodir"
vim.fn.mkdir(undo_dir, "p")
vim.opt.undodir = undo_dir
vim.opt.undofile = true

-- search
vim.opt.inccommand = "split"
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.hlsearch = true

-- UI
vim.opt.background = "dark"
vim.opt.scrolloff = 8
vim.opt.signcolumn = "yes"
vim.opt.termguicolors = true
vim.opt.cursorline = true
vim.opt.showmode = false -- lualine handles this

-- folding
vim.o.foldenable = true
vim.o.foldmethod = "expr"
vim.o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.o.foldlevel = 99
vim.o.foldlevelstart = 99
vim.o.foldcolumn = "0"

-- window splits
vim.opt.splitright = true
vim.opt.splitbelow = true

-- misc
vim.opt.guicursor = "n-v-c-sm:block,i-ci-ve:ver25,r-cr-o:hor20"
vim.opt.isfname:append("@-@")
vim.opt.updatetime = 50
vim.opt.colorcolumn = ""
vim.opt.clipboard:append("unnamedplus")
vim.opt.mouse = "a"

-- Scope colorcolumn to code files only
vim.api.nvim_create_autocmd("FileType", {
    pattern = { "python", "lua", "javascript", "typescript", "javascriptreact", "typescriptreact", "c", "cpp", "rust", "go", "java", "cs" },
    callback = function()
        vim.opt_local.colorcolumn = "80"
    end,
})

-- Better completion experience
vim.opt.completeopt = { "menuone", "noselect" }
vim.opt.pumheight = 10 -- popup menu height

-- Faster which-key
vim.opt.timeoutlen = 300

-- Show invisible chars
vim.opt.list = true
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
