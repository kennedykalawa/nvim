-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: GitLens Inline Blame Virtual Text Engine
-- ─────────────────────────────────────────────────────────────────────────────

local blame_backend = require("ktec-git.git.blame")

local M = {
    opts = {
        enabled = true,
        delay = 300,
        hl_group = "Comment",
        format = "   󰊢 %s • %s • %s",
    },
    ns = vim.api.nvim_create_namespace("ktec_git_blame"),
    timer = nil,
    last_buf = nil,
    last_lnum = nil,
    cached_blame = nil,
}

--- Format virtual text from blame info
--- @param info table
--- @return string
local function format_text(info)
    if info.is_uncommitted then
        return "   󰊢 You • Not committed yet"
    end
    local author = info.author or "Unknown"
    local time = info.relative_time or "recently"
    local summary = info.summary or ""
    if #summary > 50 then
        summary = summary:sub(1, 47) .. "..."
    end
    return string.format(M.opts.format, author, time, summary)
end

--- Clear blame virtual text in buffer
--- @param buf? number
function M.clear(buf)
    buf = buf or vim.api.nvim_get_current_buf()
    if vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_buf_clear_namespace(buf, M.ns, 0, -1)
    end
end

--- Render blame on specific line
--- @param buf number
--- @param lnum number
--- @param info table
local function render_blame(buf, lnum, info)
    if not vim.api.nvim_buf_is_valid(buf) then return end
    local cur_win = vim.api.nvim_get_current_win()
    if vim.api.nvim_win_get_buf(cur_win) ~= buf then return end
    local cur_pos = vim.api.nvim_win_get_cursor(cur_win)
    if cur_pos[1] ~= lnum then return end

    M.clear(buf)
    M.cached_blame = info

    local text = format_text(info)
    local line_count = vim.api.nvim_buf_line_count(buf)
    if lnum <= line_count then
        pcall(vim.api.nvim_buf_set_extmark, buf, M.ns, lnum - 1, 0, {
            virt_text = { { text, M.opts.hl_group } },
            virt_text_pos = "eol",
            hl_mode = "combine",
        })
    end
end

--- Update blame on current line with debouncing
function M.update()
    if not M.opts.enabled then return end

    local buf = vim.api.nvim_get_current_buf()
    if not vim.api.nvim_buf_is_valid(buf) then return end

    -- Check if buffer is a normal file
    local buftype = vim.bo[buf].buftype
    if buftype ~= "" then
        M.clear(buf)
        return
    end

    local file = vim.api.nvim_buf_get_name(buf)
    if not file or file == "" or vim.fn.filereadable(file) ~= 1 then
        M.clear(buf)
        return
    end

    local lnum = vim.api.nvim_win_get_cursor(0)[1]

    -- If line unchanged, don't re-blame
    if buf == M.last_buf and lnum == M.last_lnum then
        return
    end

    M.last_buf = buf
    M.last_lnum = lnum
    M.clear(buf)

    if M.timer then
        M.timer:stop()
    else
        M.timer = vim.uv.new_timer()
    end

    M.timer:start(M.opts.delay, 0, vim.schedule_wrap(function()
        if not vim.api.nvim_buf_is_valid(buf) then return end
        local cur_pos = vim.api.nvim_win_get_cursor(0)
        if cur_pos[1] ~= lnum then return end

        blame_backend.line(file, lnum, function(err, info)
            if not err and info then
                render_blame(buf, lnum, info)
            end
        end)
    end))
end

--- Toggle inline blame visibility
function M.toggle()
    M.opts.enabled = not M.opts.enabled
    if M.opts.enabled then
        M.update()
        vim.notify("GitLens inline blame: Enabled", vim.log.levels.INFO, { title = "Ktec-Git" })
    else
        M.clear()
        vim.notify("GitLens inline blame: Disabled", vim.log.levels.INFO, { title = "Ktec-Git" })
    end
end

--- Get blame for current line
--- @param cb function
function M.get_current_blame(cb)
    local buf = vim.api.nvim_get_current_buf()
    local file = vim.api.nvim_buf_get_name(buf)
    if not file or file == "" then
        cb("Not a valid file", nil)
        return
    end

    local lnum = vim.api.nvim_win_get_cursor(0)[1]
    blame_backend.line(file, lnum, cb)
end

--- Setup autocmds and configuration
--- @param user_opts? table
function M.setup(user_opts)
    if user_opts then
        M.opts = vim.tbl_deep_extend("force", M.opts, user_opts)
    end

    local augroup = vim.api.nvim_create_augroup("KtecGitLensBlame", { clear = true })
    vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
        group = augroup,
        callback = function()
            M.update()
        end,
    })
    vim.api.nvim_create_autocmd({ "BufLeave", "BufWinLeave" }, {
        group = augroup,
        callback = function(args)
            M.clear(args.buf)
        end,
    })
end

return M
