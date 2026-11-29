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

-- Placeholder delegates for subsequent phases
function M.open()
    local ok, status_view = pcall(require, "ktec-git.views.status")
    if ok and status_view.open then
        status_view.open()
    else
        vim.notify("ktec-git core loaded (views initializing)", vim.log.levels.INFO, { title = "ktec-git" })
    end
end

-- User commands
vim.api.nvim_create_user_command("KtecGit", function()
    M.open()
end, { desc = "Open Ktec-Git Dashboard" })

return M
