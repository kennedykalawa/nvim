-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Autoloader and global user commands
-- ─────────────────────────────────────────────────────────────────────────────

if vim.g.loaded_ktec_git == 1 then
    return
end
vim.g.loaded_ktec_git = 1

-- Global user commands available on startup
vim.api.nvim_create_user_command("KtecGit", function()
    require("ktec-git").open()
end, { desc = "Open Ktec-Git Dashboard" })

vim.api.nvim_create_user_command("KtecGitDiff", function(cmd_opts)
    local file = (#cmd_opts.args > 0) and cmd_opts.args or nil
    require("ktec-git").open_diff(file)
end, { nargs = "?", complete = "file", desc = "Open Ktec-Git Diff Studio" })

vim.api.nvim_create_user_command("KtecGitCommit", function()
    require("ktec-git").commit()
end, { desc = "Open Ktec-Git Commit Assistant" })

vim.api.nvim_create_user_command("KtecGitBranch", function()
    require("ktec-git").branch()
end, { desc = "Open Ktec-Git Branch Manager" })

vim.api.nvim_create_user_command("KtecGitGraph", function()
    require("ktec-git").graph()
end, { desc = "Open Ktec-Git Visual Graph Studio" })

vim.api.nvim_create_user_command("KtecGitBlame", function()
    require("ktec-git").inspect_blame()
end, { desc = "Inspect Git Blame on current line" })

vim.api.nvim_create_user_command("KtecGitBlameToggle", function()
    require("ktec-git").toggle_blame()
end, { desc = "Toggle GitLens inline ghost blame" })

vim.api.nvim_create_user_command("KtecGitBrowse", function()
    require("ktec-git").open_in_browser()
end, { desc = "Open file on GitHub / GitLab in browser" })

vim.api.nvim_create_user_command("KtecGitCopy", function()
    require("ktec-git").copy_permalink()
end, { desc = "Copy GitHub / GitLab permalink to clipboard" })

vim.api.nvim_create_user_command("KtecGitConflict", function()
    require("ktec-git.views.conflict").attach()
end, { desc = "Attach merge conflict resolver to buffer" })

vim.api.nvim_create_user_command("KtecGitHelp", function()
    require("ktec-git").help()
end, { desc = "Open Ktec-Git Keymaps & Action Palette" })
