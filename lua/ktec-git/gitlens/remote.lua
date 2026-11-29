-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Remote Permalinks & Web Browser Integration
-- ─────────────────────────────────────────────────────────────────────────────

local remote_backend = require("ktec-git.git.remote")

local M = {}

--- Open URL in user's default browser
--- @param url string
function M.open_url(url)
    if not url or url == "" then return end
    if vim.ui and vim.ui.open then
        vim.ui.open(url)
    else
        local cmd = vim.fn.has("mac") == 1 and "open" or "xdg-open"
        vim.fn.jobstart({ cmd, url }, { detach = true })
    end
end

--- Get file and line range for active buffer / selection
--- @param mode? string
--- @return table opts { file: string, lstart: number, lend: number }
local function get_context(mode)
    local buf = vim.api.nvim_get_current_buf()
    local file = vim.api.nvim_buf_get_name(buf)
    local lstart, lend

    if mode == "v" or mode == "V" then
        lstart = vim.fn.line("'<")
        lend = vim.fn.line("'>")
        if lstart > lend then lstart, lend = lend, lstart end
    else
        local cur = vim.api.nvim_win_get_cursor(0)
        lstart = cur[1]
        lend = cur[1]
    end

    return {
        file = (file and file ~= "") and file or nil,
        lstart = lstart,
        lend = lend,
    }
end

--- Copy permalink to system clipboard
--- @param mode? string
function M.copy_permalink(mode)
    local ctx = get_context(mode)
    remote_backend.permalink(ctx, function(err, url)
        if err or not url then
            vim.notify("Permalink error: " .. tostring(err), vim.log.levels.ERROR, { title = "Ktec-Git" })
            return
        end
        vim.fn.setreg("+", url)
        vim.notify("Copied permalink: " .. url, vim.log.levels.INFO, { title = "Ktec-Git" })
    end)
end

--- Open permalink in system web browser
--- @param mode? string
function M.open_in_browser(mode)
    local ctx = get_context(mode)
    remote_backend.permalink(ctx, function(err, url)
        if err or not url then
            vim.notify("Remote URL error: " .. tostring(err), vim.log.levels.ERROR, { title = "Ktec-Git" })
            return
        end
        M.open_url(url)
        vim.notify("Opening in browser: " .. url, vim.log.levels.INFO, { title = "Ktec-Git" })
    end)
end

return M
