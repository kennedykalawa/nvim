-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Next-generation unified Git TUI for Neovim
-- ─────────────────────────────────────────────────────────────────────────────

local config = require("ktec-git.config")

local M = {
    version = "1.0.0",
}

function M.setup(opts)
    config.setup(opts)
    require("ktec-git.gitlens.blame").setup(opts and opts.blame)
    require("ktec-git.views.conflict").setup()
end

-- Open Ktec-Git Status Dashboard
function M.open()
    require("ktec-git.views.status").open()
end

-- Open Ktec-Git Diff Studio
function M.open_diff(file, opts)
    require("ktec-git.views.diff").open(file, opts)
end

-- Open Ktec-Git Commit Assistant
function M.commit(opts)
    require("ktec-git.views.commit").open(opts)
end

-- Open Ktec-Git Branch Manager
function M.branch(opts)
    require("ktec-git.views.branch").open(opts)
end

-- Open Ktec-Git Visual Graph Studio
function M.graph(opts)
    require("ktec-git.views.graph").open(opts)
end

-- Inspect Blame card for current line
function M.inspect_blame()
    require("ktec-git.gitlens.blame").inspect()
end

-- Toggle GitLens inline ghost blame text
function M.toggle_blame()
    require("ktec-git.gitlens.blame").toggle()
end

-- Copy remote permalink to clipboard
function M.copy_permalink(mode)
    require("ktec-git.gitlens.remote").copy_permalink(mode)
end

-- Open file / lines on GitHub / GitLab in browser
function M.open_in_browser(mode)
    require("ktec-git.gitlens.remote").open_in_browser(mode)
end

-- Open Quick Actions Help & Cheat Sheet
function M.help()
    require("ktec-git.views.help").open()
end

M.status = setmetatable({}, {
    __index = function(_, k)
        return require("ktec-git.views.status")[k]
    end,
})

M.diff = setmetatable({}, {
    __index = function(_, k)
        return require("ktec-git.views.diff")[k]
    end,
})

M.commit_view = setmetatable({}, {
    __index = function(_, k)
        return require("ktec-git.views.commit")[k]
    end,
})

M.branch_view = setmetatable({}, {
    __index = function(_, k)
        return require("ktec-git.views.branch")[k]
    end,
})

M.graph_view = setmetatable({}, {
    __index = function(_, k)
        return require("ktec-git.views.graph")[k]
    end,
})

M.blame = setmetatable({}, {
    __index = function(_, k)
        return require("ktec-git.gitlens.blame")[k]
    end,
})

M.remote = setmetatable({}, {
    __index = function(_, k)
        return require("ktec-git.gitlens.remote")[k]
    end,
})

M.conflict = setmetatable({}, {
    __index = function(_, k)
        return require("ktec-git.views.conflict")[k]
    end,
})

-- User commands
vim.api.nvim_create_user_command("KtecGit", function()
    M.open()
end, { desc = "Open Ktec-Git Dashboard" })

vim.api.nvim_create_user_command("KtecGitDiff", function(cmd_opts)
    local file = (#cmd_opts.args > 0) and cmd_opts.args or nil
    M.open_diff(file)
end, { nargs = "?", complete = "file", desc = "Open Ktec-Git Diff Studio" })

vim.api.nvim_create_user_command("KtecGitCommit", function()
    M.commit()
end, { desc = "Open Ktec-Git Commit Assistant" })

vim.api.nvim_create_user_command("KtecGitBranch", function()
    M.branch()
end, { desc = "Open Ktec-Git Branch Manager" })

vim.api.nvim_create_user_command("KtecGitGraph", function()
    M.graph()
end, { desc = "Open Ktec-Git Visual Graph Studio" })

vim.api.nvim_create_user_command("KtecGitBlame", function()
    M.inspect_blame()
end, { desc = "Inspect Git Blame on current line" })

vim.api.nvim_create_user_command("KtecGitBlameToggle", function()
    M.toggle_blame()
end, { desc = "Toggle GitLens inline ghost blame" })

vim.api.nvim_create_user_command("KtecGitBrowse", function()
    M.open_in_browser()
end, { desc = "Open file on GitHub / GitLab in browser" })

vim.api.nvim_create_user_command("KtecGitCopy", function()
    M.copy_permalink()
end, { desc = "Copy GitHub / GitLab permalink to clipboard" })

vim.api.nvim_create_user_command("KtecGitConflict", function()
    require("ktec-git.views.conflict").attach()
end, { desc = "Attach merge conflict resolver to buffer" })

vim.api.nvim_create_user_command("KtecGitHelp", function()
    M.help()
end, { desc = "Open Ktec-Git Keymaps & Action Palette" })

return M
