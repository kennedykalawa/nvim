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

M.status = setmetatable({}, {
    __index = function(_, k)
        return require("ktec-git.views.status")[k]
    end,
})

-- User commands
vim.api.nvim_create_user_command("KtecGit", function()
    M.open()
end, { desc = "Open Ktec-Git Dashboard" })

return M
