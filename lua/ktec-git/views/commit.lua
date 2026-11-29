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
        title = opts.amend and "  Ktec-Git • Amend Commit (<C-s> to save update)  " or "  Ktec-Git • Commit  ",
        title_pos = "center",
        footer = "  [<C-s> / <C-c><C-c>] Save & Send  [<C-p>] Commit & Push  [<C-a>] Amend  [<Esc>] Cancel  ",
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
    if opts.amend then
        M.is_amend = true
        git.runner.run({ "log", "-1", "--pretty=%B" }, function(err, stdout)
            if not err and stdout and vim.api.nvim_buf_is_valid(buf) then
                local last_msg = vim.split(vim.trim(stdout), "\n")
                vim.api.nvim_buf_set_lines(buf, 0, -1, false, last_msg)
                update_char_guard(buf)
                vim.cmd("startinsert!")
            end
        end)
    elseif opts.type then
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

    --- Execute commit action
    --- @param should_push boolean
    local function do_commit(should_push)
        if not vim.api.nvim_buf_is_valid(buf) then return end
        local raw_lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
        local content_lines = {}
        for _, l in ipairs(raw_lines) do
            if not l:find("^%s*#") then
                table.insert(content_lines, l)
            end
        end

        local message = vim.trim(table.concat(content_lines, "\n"))
        if message == "" then
            vim.notify("Commit message cannot be empty!", vim.log.levels.WARN, { title = "Ktec-Git" })
            return
        end

        close()
        git.actions.commit(message, { amend = M.is_amend }, function(err)
            if err then
                vim.notify("Commit error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
                return
            end

            local verb = M.is_amend and "Amended commit" or "Committed"
            vim.notify(verb .. " successfully!", vim.log.levels.INFO, { title = "Ktec-Git" })

            if should_push then
                vim.notify("Pushing to remote...", vim.log.levels.INFO, { title = "Ktec-Git" })
                git.actions.push(function(err_p)
                    if err_p then
                        vim.notify("Push error: " .. err_p, vim.log.levels.ERROR, { title = "Ktec-Git" })
                    else
                        vim.notify("Successfully pushed to remote!", vim.log.levels.INFO, { title = "Ktec-Git" })
                    end
                    if M.on_commit then M.on_commit() end
                end)
            else
                if M.on_commit then M.on_commit() end
            end
        end)
    end

    --- Toggle amend mode
    local function toggle_amend()
        M.is_amend = not M.is_amend
        if M.is_amend then
            git.runner.run({ "log", "-1", "--pretty=%B" }, function(err, stdout)
                if not err and stdout and vim.api.nvim_buf_is_valid(buf) then
                    local last_msg = vim.split(vim.trim(stdout), "\n")
                    vim.api.nvim_buf_set_lines(buf, 0, -1, false, last_msg)
                    update_char_guard(buf)
                end
            end)
            vim.api.nvim_win_set_config(win, { title = "  Ktec-Git • Amend Commit (<C-s> to save update)  " })
            vim.notify("Amend mode: ON (<C-s> to save amended message)", vim.log.levels.INFO, { title = "Ktec-Git" })
        else
            vim.api.nvim_win_set_config(win, { title = "  Ktec-Git • Commit  " })
            vim.notify("Amend mode: OFF", vim.log.levels.INFO, { title = "Ktec-Git" })
        end
    end

    -- Bind commit and amend keys
    vim.keymap.set({ "n", "i" }, "<C-s>", function() do_commit(false) end, { buffer = buf, desc = "Save and commit" })
    vim.keymap.set({ "n", "i" }, "<C-c><C-c>", function() do_commit(false) end, { buffer = buf, desc = "Save and commit" })
    vim.keymap.set("n", "<leader><CR>", function() do_commit(false) end, { buffer = buf, desc = "Save and commit" })
    vim.keymap.set({ "n", "i" }, "<C-p>", function() do_commit(true) end,  { buffer = buf, desc = "Save, commit, and push" })
    vim.keymap.set({ "n", "i" }, "<C-a>", toggle_amend,                   { buffer = buf, desc = "Toggle amend mode" })

    -- Buffer-local write overrides
    vim.api.nvim_create_autocmd("BufWriteCmd", {
        buffer = buf,
        callback = function()
            do_commit(false)
        end,
    })

    vim.keymap.set("n", "q", close, { buffer = buf, silent = true, desc = "Cancel commit" })
    vim.keymap.set("n", "<Esc>", close, { buffer = buf, silent = true, desc = "Cancel commit" })
end

return M
