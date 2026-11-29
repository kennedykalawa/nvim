-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Hunk & Inline Diff Studio
-- ─────────────────────────────────────────────────────────────────────────────

local git = require("ktec-git.git")
local ui  = require("ktec-git.ui")

local M = {
    win = nil,
    buf = nil,
    renderer = nil,
    current_file = nil,
    is_cached = false,
    parsed_files = {},
    hunk_ranges = {}, -- list of { start_line, end_line, hunk_idx, hunk }
    on_close = nil,
}

--- Render formatted diff lines and hunks into the diff studio buffer
--- @param raw_diff string
--- @param parsed table[]
local function render_diff(raw_diff, parsed)
    local r = M.renderer
    if not r then return end
    r:clear()
    M.hunk_ranges = {}

    if not raw_diff or vim.trim(raw_diff) == "" then
        r:add_line({ { text = "  No differences to display for " .. (M.current_file or "repository"), hl = "Comment" } })
        r:render()
        return
    end

    local current_line_num = 1
    local hunk_counter = 0
    local active_diff_file = M.current_file

    local lines = vim.split(raw_diff, "\n")
    for _, line in ipairs(lines) do
        local prefix = line:sub(1, 1)

        if line:find("^diff %-%-git") then
            local a, b = line:match("^diff %-%-git a/(.-) b/(.-)$")
            active_diff_file = b or a or M.current_file
            r:add_line({
                { text = line, hl = "KtecGitDiffHunk" },
            }, { type = "meta_header", line = line, file = active_diff_file })
            current_line_num = current_line_num + 1
        elseif line:find("^@@") then
            hunk_counter = hunk_counter + 1
            local hunk_start = current_line_num

            r:add_line({
                { text = " " .. line, hl = "KtecGitDiffHeader" },
            }, { type = "hunk_header", hunk_idx = hunk_counter, header = line, file = active_diff_file })

            table.insert(M.hunk_ranges, {
                start_line = hunk_start,
                end_line = hunk_start,
                hunk_idx = hunk_counter,
                header = line,
                file = active_diff_file,
            })
            current_line_num = current_line_num + 1
        elseif prefix == "+" and not line:find("^%+%+%+") then
            r:add_line({
                { text = line, hl = "KtecGitDiffAdd" },
            }, { type = "diff_add", line = line, hunk_idx = hunk_counter })
            if #M.hunk_ranges > 0 then
                M.hunk_ranges[#M.hunk_ranges].end_line = current_line_num
            end
            current_line_num = current_line_num + 1
        elseif prefix == "-" and not line:find("^%-%-%-") then
            r:add_line({
                { text = line, hl = "KtecGitDiffDelete" },
            }, { type = "diff_delete", line = line, hunk_idx = hunk_counter })
            if #M.hunk_ranges > 0 then
                M.hunk_ranges[#M.hunk_ranges].end_line = current_line_num
            end
            current_line_num = current_line_num + 1
        elseif line:find("^diff %-%-git") or line:find("^index ") or line:find("^%+%+%+") or line:find("^%-%-%-") then
            r:add_line({
                { text = line, hl = "KtecGitDiffHunk" },
            }, { type = "meta_header", line = line })
            current_line_num = current_line_num + 1
        else
            r:add_line({
                { text = line, hl = "Normal" },
            }, { type = "diff_context", line = line, hunk_idx = hunk_counter })
            if #M.hunk_ranges > 0 then
                M.hunk_ranges[#M.hunk_ranges].end_line = current_line_num
            end
            current_line_num = current_line_num + 1
        end
    end

    -- Footer Actions
    ui.render_action_bar(r, {
        { key = "s", label = "Stage Hunk" },
        { key = "u", label = "Unstage Hunk" },
        { key = "]h", label = "Next Hunk" },
        { key = "[h", label = "Prev Hunk" },
        { key = "w", label = "Word Diff" },
        { key = "X", label = "Discard Hunk" },
        { key = "r", label = "Refresh" },
        { key = "q", label = "Quit" },
    })

    r:render()
end

--- Find the hunk range currently encompassing the cursor
--- @return table? hunk_range, number? hunk_idx
local function get_current_hunk()
    if not M.win or not vim.api.nvim_win_is_valid(M.win) then return nil end
    local cur_line = vim.api.nvim_win_get_cursor(M.win)[1]

    for _, range in ipairs(M.hunk_ranges) do
        if cur_line >= range.start_line and cur_line <= range.end_line then
            return range, range.hunk_idx
        end
    end
    return nil
end

--- Jump to next or previous hunk header
--- @param direction "next"|"prev"
local function jump_hunk(direction)
    if not M.win or not vim.api.nvim_win_is_valid(M.win) or #M.hunk_ranges == 0 then return end
    local cur_line = vim.api.nvim_win_get_cursor(M.win)[1]

    if direction == "next" then
        for _, range in ipairs(M.hunk_ranges) do
            if range.start_line > cur_line then
                vim.api.nvim_win_set_cursor(M.win, { range.start_line, 0 })
                return
            end
        end
        -- Wrap around to first hunk
        vim.api.nvim_win_set_cursor(M.win, { M.hunk_ranges[1].start_line, 0 })
    else
        for i = #M.hunk_ranges, 1, -1 do
            local range = M.hunk_ranges[i]
            if range.start_line < cur_line then
                vim.api.nvim_win_set_cursor(M.win, { range.start_line, 0 })
                return
            end
        end
        -- Wrap around to last hunk
        vim.api.nvim_win_set_cursor(M.win, { M.hunk_ranges[#M.hunk_ranges].start_line, 0 })
    end
end

--- Build a standard unified diff patch string for a single hunk
--- @param hunk_range table
--- @return string? patch, string? file
local function build_hunk_patch(hunk_range)
    if not M.buf or not vim.api.nvim_buf_is_valid(M.buf) then return nil end
    local file = hunk_range.file or M.current_file
    if not file then return nil end

    local buffer_lines = vim.api.nvim_buf_get_lines(M.buf, hunk_range.start_line - 1, hunk_range.end_line, false)
    if #buffer_lines == 0 then return nil end

    local patch_lines = {
        string.format("diff --git a/%s b/%s", file, file),
        string.format("--- a/%s", file),
        string.format("+++ b/%s", file),
    }

    for _, bline in ipairs(buffer_lines) do
        if bline:find("^ @@") then
            bline = bline:sub(2)
        end
        table.insert(patch_lines, bline)
    end
    table.insert(patch_lines, "")

    return table.concat(patch_lines, "\n"), file
end

--- Apply a patch directly via git apply
--- @param patch string
--- @param is_reverse boolean
--- @param is_cached boolean
--- @param cb function
local function apply_patch(patch, is_reverse, is_cached, cb)
    local root = git.runner.get_root() or vim.uv.cwd()
    local cmd = { "git", "apply", "--whitespace=nowarn" }
    if is_cached then
        table.insert(cmd, "--cached")
    end
    if is_reverse then
        table.insert(cmd, "--reverse")
    end
    table.insert(cmd, "-")

    vim.system(cmd, { cwd = root, stdin = patch, text = true }, function(res)
        vim.schedule(function()
            if res.code ~= 0 then
                local err = (res.stderr and #res.stderr > 0) and res.stderr or ("git apply failed with code " .. res.code)
                cb(vim.trim(err))
            else
                cb(nil)
            end
        end)
    end)
end

--- Stage the hunk under cursor
local function action_stage_hunk()
    local hunk_range, hunk_idx = get_current_hunk()
    if not hunk_range then
        vim.notify("Cursor is not inside a hunk", vim.log.levels.WARN, { title = "Ktec-Git" })
        return
    end

    local patch, file = build_hunk_patch(hunk_range)
    if not patch then
        vim.notify("Could not construct patch for hunk", vim.log.levels.ERROR, { title = "Ktec-Git" })
        return
    end

    apply_patch(patch, false, true, function(err)
        if err then
            vim.notify("Stage hunk error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
        else
            vim.notify(string.format("Staged hunk #%d in %s", hunk_idx or 1, file or "file"), vim.log.levels.INFO, { title = "Ktec-Git" })
            M.refresh()
        end
    end)
end

--- Unstage the hunk under cursor
local function action_unstage_hunk()
    local hunk_range, hunk_idx = get_current_hunk()
    if not hunk_range then
        vim.notify("Cursor is not inside a hunk", vim.log.levels.WARN, { title = "Ktec-Git" })
        return
    end

    local patch, file = build_hunk_patch(hunk_range)
    if not patch then
        vim.notify("Could not construct patch for hunk", vim.log.levels.ERROR, { title = "Ktec-Git" })
        return
    end

    apply_patch(patch, true, true, function(err)
        if err then
            vim.notify("Unstage hunk error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
        else
            vim.notify(string.format("Unstaged hunk #%d in %s", hunk_idx or 1, file or "file"), vim.log.levels.INFO, { title = "Ktec-Git" })
            M.refresh()
        end
    end)
end

--- Setup interactive keymaps on the diff studio buffer
--- @param buf number
local function setup_keymaps(buf)
    -- Hunk stage / unstage
    vim.keymap.set("n", "s", action_stage_hunk,   { buffer = buf, desc = "Stage hunk under cursor" })
    vim.keymap.set("n", "u", action_unstage_hunk, { buffer = buf, desc = "Unstage hunk under cursor" })

    -- Hunk navigation
    vim.keymap.set("n", "]h", function() jump_hunk("next") end, { buffer = buf, desc = "Next hunk" })
    vim.keymap.set("n", "[h", function() jump_hunk("prev") end, { buffer = buf, desc = "Previous hunk" })
    vim.keymap.set("n", "}", function() jump_hunk("next") end,  { buffer = buf, desc = "Next hunk" })
    vim.keymap.set("n", "{", function() jump_hunk("prev") end,  { buffer = buf, desc = "Previous hunk" })

    -- Refresh
    vim.keymap.set("n", "r", function()
        M.refresh(function()
            vim.notify("Diff refreshed", vim.log.levels.INFO, { title = "Ktec-Git" })
        end)
    end, { buffer = buf, desc = "Refresh diff" })
end

--- Refresh the diff studio content
--- @param cb? function
function M.refresh(cb)
    if not M.win or not vim.api.nvim_win_is_valid(M.win) then return end

    local opts = {
        file = M.current_file,
        cached = M.is_cached,
    }

    git.diff.get(opts, function(err, raw_diff, parsed)
        if err then
            vim.notify("Diff error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
            return
        end
        M.parsed_files = parsed or {}
        render_diff(raw_diff, M.parsed_files)
        if cb then cb() end
    end)
end

--- Open the Diff Studio for a given file or repository
--- @param file? string
--- @param opts? table (cached = boolean, on_close = function)
function M.open(file, opts)
    opts = opts or {}
    M.current_file = file
    M.is_cached = opts.cached or false
    M.on_close = opts.on_close

    local title = "Diff Studio" .. (file and (" • " .. file) or " • Working Tree")
    if M.is_cached then title = title .. " (Staged)" end

    local win, buf = ui.window.create({
        title = title,
        width_ratio = 0.90,
        height_ratio = 0.85,
        on_close = function()
            M.win = nil
            M.buf = nil
            M.renderer = nil
            if M.on_close then M.on_close() end
        end,
    })

    M.win = win
    M.buf = buf
    M.renderer = ui.renderer.new(buf)
    setup_keymaps(buf)

    M.refresh()
end

return M
