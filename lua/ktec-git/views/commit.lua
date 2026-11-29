-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Conventional Commit Assistant Modal
-- ─────────────────────────────────────────────────────────────────────────────

local git    = require("ktec-git.git")
local ui     = require("ktec-git.ui")
local config = require("ktec-git.config")

local M = {
    win = nil,
    buf = nil,
    is_amend = false,
    on_commit = nil,
}

local char_ns = vim.api.nvim_create_namespace("KtecGitCommitGuard")

--- Update character guard virtual text on line 1 (subject line)
local function update_char_guard(buf)
    if not vim.api.nvim_buf_is_valid(buf) then return end
    vim.api.nvim_buf_clear_namespace(buf, char_ns, 0, -1)

    local lines = vim.api.nvim_buf_get_lines(buf, 0, 1, false)
    local subject = lines[1] or ""
    local len = #subject

    local guard_text, guard_hl
    if len == 0 then
        guard_text = "  (Subject empty)"
        guard_hl = "Comment"
    elseif len <= 50 then
        guard_text = string.format("  (%d/50 chars)", len)
        guard_hl = "Comment"
    elseif len <= 72 then
        guard_text = string.format("  (%d/50 chars - consider shortening)", len)
        guard_hl = "DiagnosticWarn"
    else
        guard_text = string.format("  (%d/72 chars - subject too long!)", len)
        guard_hl = "DiagnosticError"
    end

    vim.api.nvim_buf_set_extmark(buf, char_ns, 0, 0, {
        virt_text = { { guard_text, guard_hl } },
        virt_text_pos = "eol",
    })
end

--- Open the Commit Assistant Modal
--- @param opts? table (on_commit = function)
function M.open(opts)
    opts = opts or {}
    M.on_commit = opts.on_commit
    M.is_amend = false

    local dims = ui.window.calculate_dimensions(0.65, 0.45)
    local buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].buftype = ""
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].filetype = "gitcommit"

    local win = vim.api.nvim_open_win(buf, true, {
        relative = "editor",
        width = dims.width,
        height = dims.height,
        row = dims.row,
        col = dims.col,
        border = "rounded",
        title = "  Ktec-Git • Commit  ",
        title_pos = "center",
        footer = "  [<C-s>] Commit  [<C-p>] Commit & Push  [<C-a>] Amend  [<Esc>] Cancel  ",
        footer_pos = "center",
        style = "minimal",
    })

    M.win = win
    M.buf = buf

    vim.wo[win].winhighlight = "Normal:KtecGitNormal,FloatBorder:KtecGitBorder,FloatTitle:KtecGitTitle,FloatFooter:KtecGitBorder"
    vim.wo[win].wrap = true
    vim.wo[win].cursorline = true
    vim.wo[win].spell = true

    -- Preload conventional commit types or use provided type
    if opts.type then
        local initial_line = opts.type .. ": "
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, { initial_line, "", "" })
        vim.api.nvim_win_set_cursor(win, { 1, #initial_line })
        vim.cmd("startinsert!")
        update_char_guard(buf)
    elseif opts.skip_select then
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "", "", "" })
        vim.api.nvim_win_set_cursor(win, { 1, 0 })
        vim.cmd("startinsert!")
        update_char_guard(buf)
    else
        local choices = {}
        for _, cc in ipairs(config.options.conventional_commits or {}) do
            table.insert(choices, string.format("%s: %s", cc.type, cc.desc))
        end
        table.insert(choices, "manual: custom commit message without prefix")

        vim.ui.select(choices, { prompt = "Select Commit Type:" }, function(choice)
            if not vim.api.nvim_win_is_valid(win) or not vim.api.nvim_buf_is_valid(buf) then return end

            if choice and not choice:find("^manual") then
                local type_name = choice:match("^(%w+):")
                local initial_line = type_name .. ": "
                vim.api.nvim_buf_set_lines(buf, 0, -1, false, { initial_line, "", "" })
                vim.api.nvim_win_set_cursor(win, { 1, #initial_line })
            else
                vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "", "", "" })
                vim.api.nvim_win_set_cursor(win, { 1, 0 })
            end

            vim.cmd("startinsert!")
            update_char_guard(buf)
        end)
    end

    -- Character guard listener
    vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "CursorMoved", "CursorMovedI" }, {
        buffer = buf,
        callback = function()
            update_char_guard(buf)
        end,
    })

    -- Cancel keymaps in normal mode
    local function close()
        if vim.api.nvim_win_is_valid(win) then
            vim.api.nvim_win_close(win, true)
        end
        M.win = nil
        M.buf = nil
    end

    vim.keymap.set("n", "q", close, { buffer = buf, silent = true, desc = "Cancel commit" })
    vim.keymap.set("n", "<Esc>", close, { buffer = buf, silent = true, desc = "Cancel commit" })
end

return M
