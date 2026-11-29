-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Next-generation unified Git TUI for Neovim
-- ─────────────────────────────────────────────────────────────────────────────

local config = require("ktec-git.config")

local M = {
    version = "1.0.0",
}

function M.setup(opts)
    config.setup(opts)
end

-- Open Ktec-Git Status Dashboard
function M.open()
    require("ktec-git.views.status").open()
end

-- Open Ktec-Git Diff Studio
function M.open_diff(file, opts)
    require("ktec-git.views.diff").open(file, opts)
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

-- User commands
vim.api.nvim_create_user_command("KtecGit", function()
    M.open()
end, { desc = "Open Ktec-Git Dashboard" })

vim.api.nvim_create_user_command("KtecGitDiff", function(cmd_opts)
    local file = (#cmd_opts.args > 0) and cmd_opts.args or nil
    M.open_diff(file)
end, { nargs = "?", complete = "file", desc = "Open Ktec-Git Diff Studio" })

return M
