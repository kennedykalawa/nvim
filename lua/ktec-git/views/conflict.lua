-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Visual 3-Way Merge Conflict Resolver View
-- ─────────────────────────────────────────────────────────────────────────────

local M = {
    ns = vim.api.nvim_create_namespace("ktec_git_conflict"),
}

--- Parse conflict blocks in a buffer
--- @param buf number
--- @return table[] conflicts
function M.find_conflicts(buf)
    if not vim.api.nvim_buf_is_valid(buf) then return {} end
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local conflicts = {}

    local current = nil
    for idx, line in ipairs(lines) do
        if line:find("^<<<<<<<") then
            current = {
                start_line = idx,
                ours_label = line:gsub("^<<<<<<<%s*", ""),
                ours_lines = {},
                theirs_lines = {},
                in_ours = true,
                in_theirs = false,
            }
        elseif current and line:find("^=======") then
            current.sep_line = idx
            current.in_ours = false
            current.in_theirs = true
        elseif current and line:find("^>>>>>>>") then
            current.end_line = idx
            current.theirs_label = line:gsub("^>>>>>>>%s*", "")
            table.insert(conflicts, current)
            current = nil
        elseif current then
            if current.in_ours then
                table.insert(current.ours_lines, line)
            elseif current.in_theirs then
                table.insert(current.theirs_lines, line)
            end
        end
    end

    return conflicts
end

--- Get conflict block at current cursor position
--- @param buf? number
--- @return table? conflict, number? index
function M.get_current_conflict(buf)
    buf = buf or vim.api.nvim_get_current_buf()
    local cursor = vim.api.nvim_win_get_cursor(0)
    local lnum = cursor[1]
    local conflicts = M.find_conflicts(buf)

    for i, c in ipairs(conflicts) do
        if lnum >= c.start_line and lnum <= c.end_line then
            return c, i
        end
    end

    -- Return closest or first if any
    return conflicts[1], 1
end

--- Decorate conflict markers with highlights and badges
--- @param buf? number
function M.highlight(buf)
    buf = buf or vim.api.nvim_get_current_buf()
    if not vim.api.nvim_buf_is_valid(buf) then return end
    vim.api.nvim_buf_clear_namespace(buf, M.ns, 0, -1)

    local conflicts = M.find_conflicts(buf)
    for _, c in ipairs(conflicts) do
        -- Ours marker badge
        pcall(vim.api.nvim_buf_set_extmark, buf, M.ns, c.start_line - 1, 0, {
            line_hl_group = "DiffAdd",
            virt_text = { { "  [o] Keep Ours (Current Change)", "KtecGitBranch" } },
            virt_text_pos = "eol",
        })

        -- Middle separator
        if c.sep_line then
            pcall(vim.api.nvim_buf_set_extmark, buf, M.ns, c.sep_line - 1, 0, {
                line_hl_group = "DiffChange",
                virt_text = { { "  [b] Keep Both", "KtecGitKey" } },
                virt_text_pos = "eol",
            })
        end

        -- Theirs marker badge
        pcall(vim.api.nvim_buf_set_extmark, buf, M.ns, c.end_line - 1, 0, {
            line_hl_group = "DiffDelete",
            virt_text = { { "  [t] Keep Theirs (Incoming Change)", "KtecGitAhead" } },
            virt_text_pos = "eol",
        })
    end
end

--- Replace a conflict block with chosen replacement lines
--- @param buf number
--- @param conflict table
--- @param replacement string[]
local function resolve_conflict(buf, conflict, replacement)
    local start_idx = conflict.start_line - 1
    local end_idx = conflict.end_line
    vim.api.nvim_buf_set_lines(buf, start_idx, end_idx, false, replacement)
    M.highlight(buf)
end

--- Choose Ours (Current change)
--- @param buf? number
function M.choose_ours(buf)
    buf = buf or vim.api.nvim_get_current_buf()
    local c = M.get_current_conflict(buf)
    if not c then
        vim.notify("No merge conflict under cursor", vim.log.levels.WARN, { title = "Ktec-Git" })
        return
    end
    resolve_conflict(buf, c, c.ours_lines)
    vim.notify("Resolved conflict: Kept Ours", vim.log.levels.INFO, { title = "Ktec-Git" })
end

--- Choose Theirs (Incoming change)
--- @param buf? number
function M.choose_theirs(buf)
    buf = buf or vim.api.nvim_get_current_buf()
    local c = M.get_current_conflict(buf)
    if not c then
        vim.notify("No merge conflict under cursor", vim.log.levels.WARN, { title = "Ktec-Git" })
        return
    end
    resolve_conflict(buf, c, c.theirs_lines)
    vim.notify("Resolved conflict: Kept Theirs", vim.log.levels.INFO, { title = "Ktec-Git" })
end

--- Choose Both (Ours followed by Theirs)
--- @param buf? number
function M.choose_both(buf)
    buf = buf or vim.api.nvim_get_current_buf()
    local c = M.get_current_conflict(buf)
    if not c then
        vim.notify("No merge conflict under cursor", vim.log.levels.WARN, { title = "Ktec-Git" })
        return
    end
    local combined = {}
    for _, l in ipairs(c.ours_lines) do table.insert(combined, l) end
    for _, l in ipairs(c.theirs_lines) do table.insert(combined, l) end
    resolve_conflict(buf, c, combined)
    vim.notify("Resolved conflict: Kept Both", vim.log.levels.INFO, { title = "Ktec-Git" })
end

--- Choose None (Remove conflict block entirely)
--- @param buf? number
function M.choose_none(buf)
    buf = buf or vim.api.nvim_get_current_buf()
    local c = M.get_current_conflict(buf)
    if not c then
        vim.notify("No merge conflict under cursor", vim.log.levels.WARN, { title = "Ktec-Git" })
        return
    end
    resolve_conflict(buf, c, {})
    vim.notify("Resolved conflict: Removed", vim.log.levels.INFO, { title = "Ktec-Git" })
end

--- Jump to next conflict in buffer
--- @param buf? number
function M.next_conflict(buf)
    buf = buf or vim.api.nvim_get_current_buf()
    local lnum = vim.api.nvim_win_get_cursor(0)[1]
    local conflicts = M.find_conflicts(buf)

    for _, c in ipairs(conflicts) do
        if c.start_line > lnum then
            vim.api.nvim_win_set_cursor(0, { c.start_line, 0 })
            return
        end
    end

    if #conflicts > 0 then
        -- Wrap around to first
        vim.api.nvim_win_set_cursor(0, { conflicts[1].start_line, 0 })
    else
        vim.notify("No merge conflicts found in buffer", vim.log.levels.INFO, { title = "Ktec-Git" })
    end
end

--- Jump to previous conflict in buffer
--- @param buf? number
function M.prev_conflict(buf)
    buf = buf or vim.api.nvim_get_current_buf()
    local lnum = vim.api.nvim_win_get_cursor(0)[1]
    local conflicts = M.find_conflicts(buf)

    for i = #conflicts, 1, -1 do
        local c = conflicts[i]
        if c.start_line < lnum then
            vim.api.nvim_win_set_cursor(0, { c.start_line, 0 })
            return
        end
    end

    if #conflicts > 0 then
        -- Wrap around to last
        vim.api.nvim_win_set_cursor(0, { conflicts[#conflicts].start_line, 0 })
    else
        vim.notify("No merge conflicts found in buffer", vim.log.levels.INFO, { title = "Ktec-Git" })
    end
end

--- Attach conflict keymaps and highlights to buffer
--- @param buf? number
function M.attach(buf)
    buf = buf or vim.api.nvim_get_current_buf()
    local conflicts = M.find_conflicts(buf)
    if #conflicts == 0 then return end

    M.highlight(buf)

    local map = function(lhs, rhs, desc)
        vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = desc, silent = true })
    end

    map("]x", M.next_conflict, "Next merge conflict")
    map("[x", M.prev_conflict, "Prev merge conflict")
    map("<leader>gco", M.choose_ours, "Conflict: Choose Ours")
    map("<leader>gct", M.choose_theirs, "Conflict: Choose Theirs")
    map("<leader>gcb", M.choose_both, "Conflict: Choose Both")
    map("<leader>gc0", M.choose_none, "Conflict: Choose None")
end

--- Setup autocmd to detect conflicts automatically on BufRead
function M.setup()
    local augroup = vim.api.nvim_create_augroup("KtecGitConflictResolver", { clear = true })
    vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
        group = augroup,
        callback = function(args)
            if vim.bo[args.buf].buftype == "" then
                M.attach(args.buf)
            end
        end,
    })
end

return M
