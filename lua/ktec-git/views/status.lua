-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Unified Status Dashboard View
-- ─────────────────────────────────────────────────────────────────────────────

local git = require("ktec-git.git")
local ui  = require("ktec-git.ui")

local M = {
    active_layout = nil,
    left_renderer = nil,
    right_renderer = nil,
    navigator = nil,
    last_status = nil,
}

--- Populate the status buffer with all git sections
--- @param status table Parsed git status
--- @param commits table[] Recent commits
--- @param stashes table[] Recent stashes
local function render_dashboard(status, commits, stashes)
    local r = M.left_renderer
    if not r then return end
    r:clear()

    local root = git.runner.get_root() or "repo"
    local repo_name = vim.fs.basename(root) or "repo"
    local branch_name = status.branch.name or "HEAD"
    local ahead = status.branch.ahead or 0
    local behind = status.branch.behind or 0

    -- Header title line
    local title_spans = {
        { text = "  " .. branch_name, hl = "KtecGitBranch" },
    }
    if ahead > 0 then
        table.insert(title_spans, { text = " ↑" .. ahead, hl = "KtecGitAhead" })
    end
    if behind > 0 then
        table.insert(title_spans, { text = " ↓" .. behind, hl = "KtecGitBehind" })
    end
    table.insert(title_spans, { text = "  •  " .. repo_name, hl = "Comment" })
    r:add_line(title_spans, { type = "title_header" })
    r:add_empty()

    -- 1. Merge Conflicts (if any)
    if #status.conflicts > 0 then
        r:add_line({
            { text = " [✖] MERGE CONFLICTS (" .. #status.conflicts .. ")", hl = "KtecGitConflict" },
        }, { type = "conflicts_header" })
        for _, file in ipairs(status.conflicts) do
            r:add_line({
                { text = "   ✖ ", hl = "KtecGitConflict" },
                { text = file.status .. " ", hl = "KtecGitConflict" },
                { text = file.path, hl = "Normal" },
            }, { type = "conflict_file", path = file.path, status = file.status })
        end
        r:add_empty()
    end

    -- 2. Staged Changes
    if #status.staged > 0 then
        r:add_line({
            { text = " [+] STAGED CHANGES (" .. #status.staged .. ")", hl = "KtecGitHeader" },
        }, { type = "staged_header" })
        for _, file in ipairs(status.staged) do
            r:add_line({
                { text = "   ● ", hl = "KtecGitStaged" },
                { text = file.status .. " ", hl = "KtecGitStaged" },
                { text = file.path, hl = "Normal" },
                { text = file.orig_path and (" (" .. file.orig_path .. ")") or "", hl = "Comment" },
            }, { type = "staged_file", path = file.path, status = file.status })
        end
        r:add_empty()
    end

    -- 3. Unstaged Changes
    if #status.unstaged > 0 then
        r:add_line({
            { text = " [-] UNSTAGED CHANGES (" .. #status.unstaged .. ")", hl = "KtecGitHeader" },
        }, { type = "unstaged_header" })
        for _, file in ipairs(status.unstaged) do
            r:add_line({
                { text = "   ○ ", hl = "KtecGitUnstaged" },
                { text = file.status .. " ", hl = "KtecGitUnstaged" },
                { text = file.path, hl = "Normal" },
            }, { type = "unstaged_file", path = file.path, status = file.status })
        end
        r:add_empty()
    end

    -- 4. Untracked Files
    if #status.untracked > 0 then
        r:add_line({
            { text = " [?] UNTRACKED FILES (" .. #status.untracked .. ")", hl = "KtecGitHeader" },
        }, { type = "untracked_header" })
        for _, file in ipairs(status.untracked) do
            r:add_line({
                { text = "   ◌ ", hl = "KtecGitUntracked" },
                { text = "? ", hl = "KtecGitUntracked" },
                { text = file.path, hl = "Normal" },
            }, { type = "untracked_file", path = file.path, status = "?" })
        end
        r:add_empty()
    end

    -- If working tree is completely clean
    if status.stats.total_changes == 0 then
        r:add_line({
            { text = "   ✔ Working tree clean, nothing to commit", hl = "KtecGitAhead" },
        }, { type = "clean_notice" })
        r:add_empty()
    end

    -- 5. Recent Commits
    if commits and #commits > 0 then
        local count = math.min(#commits, 5)
        r:add_line({
            { text = " 📜 RECENT COMMITS", hl = "KtecGitHeader" },
        }, { type = "commits_header" })
        for i = 1, count do
            local c = commits[i]
            r:add_line({
                { text = "   * ", hl = "Comment" },
                { text = c.short_hash .. " ", hl = "KtecGitCommitHash" },
                { text = c.subject, hl = "KtecGitCommitMsg" },
                { text = " (" .. c.time_ago .. ")", hl = "KtecGitCommitTime" },
            }, { type = "commit_item", hash = c.hash, short_hash = c.short_hash, subject = c.subject })
        end
        r:add_empty()
    end

    -- 6. Stashes
    if stashes and #stashes > 0 then
        r:add_line({
            { text = " 📦 STASHES (" .. #stashes .. ")", hl = "KtecGitHeader" },
        }, { type = "stashes_header" })
        for _, s in ipairs(stashes) do
            r:add_line({
                { text = "   " .. s.id .. ": ", hl = "KtecGitKey" },
                { text = s.message, hl = "Normal" },
                { text = " (" .. s.time .. ")", hl = "Comment" },
            }, { type = "stash_item", id = s.id, index = s.index })
        end
        r:add_empty()
    end

    -- Footer Actions
    ui.render_action_bar(r, {
        { key = "s", label = "Stage" },
        { key = "u", label = "Unstage" },
        { key = "a", label = "Stage All" },
        { key = "U", label = "Unstage All" },
        { key = "c", label = "Commit" },
        { key = "P", label = "Push" },
        { key = "p", label = "Pull" },
        { key = "X", label = "Discard" },
        { key = "r", label = "Refresh" },
        { key = "q", label = "Quit" },
    })

    r:render()
end

--- Handle staging action for current item or selection
local function action_stage()
    if not M.navigator then return end
    local items = M.navigator.get_selected_range()

    if #items == 0 then
        local cur_item = M.navigator.get_current_item()
        if cur_item and (cur_item.type == "unstaged_header" or cur_item.type == "untracked_header") then
            git.actions.stage_all(function(err)
                if err then vim.notify("Stage error: " .. err, vim.log.levels.ERROR) end
                M.refresh()
            end)
            return
        end
        return
    end

    local remaining = #items
    for _, item in ipairs(items) do
        if item.path and (item.type == "unstaged_file" or item.type == "untracked_file") then
            git.actions.stage_file(item.path, function(err)
                remaining = remaining - 1
                if err then vim.notify("Stage failed: " .. err, vim.log.levels.ERROR) end
                if remaining <= 0 then
                    M.refresh()
                end
            end)
        else
            remaining = remaining - 1
            if remaining <= 0 then
                M.refresh()
            end
        end
    end
end

--- Handle unstaging action for current item or selection
local function action_unstage()
    if not M.navigator then return end
    local items = M.navigator.get_selected_range()

    if #items == 0 then
        local cur_item = M.navigator.get_current_item()
        if cur_item and cur_item.type == "staged_header" then
            git.actions.unstage_all(function(err)
                if err then vim.notify("Unstage error: " .. err, vim.log.levels.ERROR) end
                M.refresh()
            end)
            return
        end
        return
    end

    local remaining = #items
    for _, item in ipairs(items) do
        if item.path and item.type == "staged_file" then
            git.actions.unstage_file(item.path, function(err)
                remaining = remaining - 1
                if err then vim.notify("Unstage failed: " .. err, vim.log.levels.ERROR) end
                if remaining <= 0 then
                    M.refresh()
                end
            end)
        else
            remaining = remaining - 1
            if remaining <= 0 then
                M.refresh()
            end
        end
    end
end

--- Setup interactive keymaps on the status buffer
--- @param buf number
local function setup_keymaps(buf)
    -- Stage / Unstage
    vim.keymap.set({ "n", "v" }, "s", action_stage,   { buffer = buf, desc = "Stage file / selection" })
    vim.keymap.set({ "n", "v" }, "u", action_unstage, { buffer = buf, desc = "Unstage file / selection" })

    -- Stage All / Unstage All
    vim.keymap.set("n", "a", function()
        git.actions.stage_all(function(err)
            if err then vim.notify("Stage all error: " .. err, vim.log.levels.ERROR) end
            M.refresh()
        end)
    end, { buffer = buf, desc = "Stage all changes" })

    vim.keymap.set("n", "U", function()
        git.actions.unstage_all(function(err)
            if err then vim.notify("Unstage all error: " .. err, vim.log.levels.ERROR) end
            M.refresh()
        end)
    end, { buffer = buf, desc = "Unstage all changes" })
end

--- Refresh all dashboard sections from git
--- @param cb? function
function M.refresh(cb)
    if not M.active_layout then return end

    git.status.get(function(err, status)
        if err then
            vim.notify("Git error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
            return
        end
        M.last_status = status

        git.log.get({ max_count = 5 }, function(_, commits)
            git.stash.list(function(_, stashes)
                render_dashboard(status, commits or {}, stashes or {})
                if cb then cb() end
            end)
        end)
    end)
end

--- Open the Ktec-Git Status Dashboard
function M.open()
    if M.active_layout then
        M.refresh()
        return
    end

    local layout = ui.layout.create_dual_pane({
        left_title = "Ktec-Git",
        right_title = "Diff Preview",
        left_ratio = 0.44,
        on_close = function()
            M.active_layout = nil
            M.left_renderer = nil
            M.right_renderer = nil
            M.navigator = nil
        end,
    })

    M.active_layout = layout
    M.left_renderer = ui.renderer.new(layout.left_buf)
    M.right_renderer = ui.renderer.new(layout.right_buf)

    -- Attach navigation
    M.navigator = ui.navigator.attach(layout.left_win, layout.left_buf, M.left_renderer)
    setup_keymaps(layout.left_buf)

    M.refresh()
end

return M
