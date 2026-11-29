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
        { key = "c", label = "Commit" },
        { key = "A", label = "Amend" },
        { key = "z", label = "Stash" },
        { key = "b", label = "Branch" },
        { key = "G", label = "Graph" },
        { key = "P", label = "Push" },
        { key = "F", label = "Force Push" },
        { key = "p", label = "Pull" },
        { key = "f", label = "Fetch" },
        { key = "X", label = "Discard" },
        { key = "r", label = "Refresh" },
        { key = "?", label = "Help" },
        { key = "q", label = "Quit" },
    })

    r:render()
end

--- Render diff or commit preview on the right pane
--- @param item table?
local function render_preview(item)
    local r = M.right_renderer
    if not r or not M.active_layout then return end
    r:clear()

    if not item or not item.type then
        r:add_line({ { text = "  No file selected for preview", hl = "Comment" } })
        r:render()
        return
    end

    local function render_diff_lines(raw_diff, title)
        r:clear()
        if not raw_diff or vim.trim(raw_diff) == "" then
            r:add_line({ { text = "  Binary file or no differences found", hl = "Comment" } })
            r:render()
            return
        end

        local lines = vim.split(raw_diff, "\n")
        for _, line in ipairs(lines) do
            local prefix = line:sub(1, 1)
            if prefix == "+" and not line:find("^%+%+%+") then
                r:add_line({ { text = line, hl = "KtecGitDiffAdd" } })
            elseif prefix == "-" and not line:find("^%-%-%-") then
                r:add_line({ { text = line, hl = "KtecGitDiffDelete" } })
            elseif line:find("^@@") then
                r:add_line({ { text = line, hl = "KtecGitDiffHeader" } })
            elseif line:find("^diff %-%-git") or line:find("^index ") or line:find("^%+%+%+") or line:find("^%-%-%-") then
                r:add_line({ { text = line, hl = "KtecGitDiffHunk" } })
            else
                r:add_line({ { text = line, hl = "Normal" } })
            end
        end
        r:render()
    end

    if item.type == "staged_file" then
        git.diff.get({ file = item.path, cached = true }, function(err, raw)
            render_diff_lines(raw, "Staged Diff: " .. item.path)
        end)
    elseif item.type == "unstaged_file" or item.type == "conflict_file" then
        git.diff.get({ file = item.path, cached = false }, function(err, raw)
            render_diff_lines(raw, "Unstaged Diff: " .. item.path)
        end)
    elseif item.type == "untracked_file" then
        r:add_line({ { text = "  [Untracked file] " .. item.path, hl = "KtecGitUntracked" } })
        r:add_empty()
        local full_path = (git.runner.get_root() or "") .. "/" .. item.path
        local f = io.open(full_path, "r")
        if f then
            local count = 0
            for l in f:lines() do
                count = count + 1
                if count > 150 then
                    r:add_line({ { text = "  ... (truncated)", hl = "Comment" } })
                    break
                end
                r:add_line({ { text = "+ " .. l, hl = "KtecGitDiffAdd" } })
            end
            f:close()
        end
        r:render()
    elseif item.type == "commit_item" then
        git.log.show(item.hash, function(err, stdout)
            render_diff_lines(stdout, "Commit: " .. item.short_hash)
        end)
    elseif item.type == "stash_item" then
        git.runner.run({ "stash", "show", "-p", item.id }, function(err, stdout)
            render_diff_lines(stdout, "Stash: " .. item.id)
        end)
    else
        r:add_line({ { text = "  Select a file or commit to preview diff", hl = "Comment" } })
        r:render()
    end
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

--- Handle discard action with confirmation
local function action_discard()
    if not M.navigator then return end
    local item = M.navigator.get_current_item()
    if not item then
        vim.notify("No item selected", vim.log.levels.WARN, { title = "Ktec-Git" })
        return
    end

    -- Bulk discard for unstaged changes
    if item.type == "unstaged_header" then
        vim.ui.select({ "Yes, discard ALL unstaged changes", "Cancel" }, {
            prompt = "Discard all unstaged working tree changes?",
        }, function(choice)
            if choice and choice:find("^Yes") then
                git.actions.discard_all("unstaged", function(err)
                    if err then vim.notify("Discard error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
                    else vim.notify("Discarded all unstaged changes", vim.log.levels.INFO, { title = "Ktec-Git" }) M.refresh() end
                end)
            end
        end)
        return
    end

    -- Bulk clean for untracked files
    if item.type == "untracked_header" then
        vim.ui.select({ "Yes, delete ALL untracked files", "Cancel" }, {
            prompt = "Delete all untracked files?",
        }, function(choice)
            if choice and choice:find("^Yes") then
                git.actions.discard_all("untracked", function(err)
                    if err then vim.notify("Clean error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
                    else vim.notify("Deleted all untracked files", vim.log.levels.INFO, { title = "Ktec-Git" }) M.refresh() end
                end)
            end
        end)
        return
    end

    -- Drop stash
    if item.type == "stash_item" then
        vim.ui.select({ "Yes, drop stash " .. item.id, "Cancel" }, {
            prompt = "Drop stash " .. item.id .. "?",
        }, function(choice)
            if choice and choice:find("^Yes") then
                git.stash.drop(item.id, function(err)
                    if err then vim.notify("Stash drop error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
                    else vim.notify("Dropped stash " .. item.id, vim.log.levels.INFO, { title = "Ktec-Git" }) M.refresh() end
                end)
            end
        end)
        return
    end

    if not item.path then
        vim.notify("No file selected to discard", vim.log.levels.WARN, { title = "Ktec-Git" })
        return
    end

    if item.type == "staged_file" then
        vim.notify("File is staged. Unstage it first with [u] before discarding.", vim.log.levels.WARN, { title = "Ktec-Git" })
        return
    end

    local is_untracked = (item.type == "untracked_file")
    local prompt = string.format("Discard changes to %s?", item.path)

    vim.ui.select({ "Yes, discard changes", "Cancel" }, {
        prompt = prompt,
    }, function(choice)
        if choice == "Yes, discard changes" then
            git.actions.discard_file(item.path, is_untracked, function(err)
                if err then
                    vim.notify("Discard error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
                else
                    vim.notify("Discarded: " .. item.path, vim.log.levels.INFO, { title = "Ktec-Git" })
                    M.refresh()
                end
            end)
        end
    end)
end

--- Handle stash push / create
local function action_stash_create()
    vim.ui.input({ prompt = "Stash message (optional): " }, function(msg)
        if msg == nil then return end
        vim.notify("Stashing changes...", vim.log.levels.INFO, { title = "Ktec-Git" })
        git.stash.push(msg, true, function(err)
            if err then
                vim.notify("Stash error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
            else
                vim.notify("Stashed changes successfully!", vim.log.levels.INFO, { title = "Ktec-Git" })
                M.refresh()
            end
        end)
    end)
end

--- Handle stash pop
local function action_stash_pop(item)
    item = item or (M.navigator and M.navigator.get_current_item())
    local target = item and item.id or "stash@{0}"
    vim.notify("Popping " .. target .. "...", vim.log.levels.INFO, { title = "Ktec-Git" })
    git.stash.pop(target, function(err)
        if err then
            vim.notify("Stash pop error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
        else
            vim.notify("Popped " .. target .. " successfully!", vim.log.levels.INFO, { title = "Ktec-Git" })
            M.refresh()
        end
    end)
end

--- Handle stash apply
local function action_stash_apply(item)
    item = item or (M.navigator and M.navigator.get_current_item())
    local target = item and item.id or "stash@{0}"
    vim.notify("Applying " .. target .. "...", vim.log.levels.INFO, { title = "Ktec-Git" })
    git.stash.apply(target, function(err)
        if err then
            vim.notify("Stash apply error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
        else
            vim.notify("Applied " .. target .. " successfully!", vim.log.levels.INFO, { title = "Ktec-Git" })
            M.refresh()
        end
    end)
end

--- Handle commit reset
local function action_commit_reset(item)
    if not item or item.type ~= "commit_item" then return end
    vim.ui.select({
        "Soft: keep changes staged",
        "Mixed: keep changes unstaged",
        "Hard: discard all working changes",
        "Cancel",
    }, { prompt = "Reset to " .. item.short_hash .. " (" .. item.subject .. "):" }, function(choice)
        if not choice or choice == "Cancel" then return end
        local mode = choice:match("^(%w+):"):lower()
        git.actions.reset(item.hash, mode, function(err)
            if err then
                vim.notify("Reset error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
            else
                vim.notify("Reset (" .. mode .. ") to " .. item.short_hash .. " done!", vim.log.levels.INFO, { title = "Ktec-Git" })
                M.refresh()
            end
        end)
    end)
end

--- Handle commit revert
local function action_commit_revert(item)
    if not item or item.type ~= "commit_item" then return end
    vim.ui.select({ "Yes, revert " .. item.short_hash, "Cancel" }, {
        prompt = "Revert commit " .. item.short_hash .. " (" .. item.subject .. ")?",
    }, function(choice)
        if choice and choice:find("^Yes") then
            git.actions.revert(item.hash, function(err)
                if err then
                    vim.notify("Revert error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
                else
                    vim.notify("Reverted " .. item.short_hash, vim.log.levels.INFO, { title = "Ktec-Git" })
                    M.refresh()
                end
            end)
        end
    end)
end

--- Handle commit cherry pick
local function action_commit_cherry_pick(item)
    if not item or item.type ~= "commit_item" then return end
    vim.notify("Cherry-picking " .. item.short_hash .. "...", vim.log.levels.INFO, { title = "Ktec-Git" })
    git.actions.cherry_pick(item.hash, function(err)
        if err then
            vim.notify("Cherry-pick error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
        else
            vim.notify("Cherry-picked " .. item.short_hash .. "!", vim.log.levels.INFO, { title = "Ktec-Git" })
            M.refresh()
        end
    end)
end

--- Handle commit yank hash
local function action_commit_yank(item)
    if not item or item.type ~= "commit_item" then return end
    vim.fn.setreg("+", item.hash)
    vim.notify("Copied commit hash to clipboard: " .. item.short_hash, vim.log.levels.INFO, { title = "Ktec-Git" })
end

--- Handle force push with lease
local function action_force_push()
    vim.ui.select({ "Yes, force push (--force-with-lease)", "Cancel" }, {
        prompt = "WARNING: Force push to remote?",
    }, function(choice)
        if choice and choice:find("^Yes") then
            vim.notify("Force pushing to remote...", vim.log.levels.INFO, { title = "Ktec-Git" })
            git.actions.push(nil, nil, { force = true }, function(err)
                if err then
                    vim.notify("Force push error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
                else
                    vim.notify("Successfully force pushed to remote!", vim.log.levels.INFO, { title = "Ktec-Git" })
                end
                M.refresh()
            end)
        end
    end)
end

--- Setup interactive keymaps on the status buffer
--- @param buf number
local function setup_keymaps(buf)
    -- Open Diff Studio or Pop Stash on Enter
    local function action_primary()
        if not M.navigator then return end
        local item = M.navigator.get_current_item()
        if item and item.type == "stash_item" then
            action_stash_pop(item)
            return
        end
        local file = item and item.path or nil
        local cached = item and (item.type == "staged_file") or false
        require("ktec-git.views.diff").open(file, {
            cached = cached,
            on_close = function() M.refresh() end,
        })
    end

    vim.keymap.set("n", "d", action_primary, { buffer = buf, desc = "Open Diff Studio" })
    vim.keymap.set("n", "<CR>", action_primary, { buffer = buf, desc = "Primary Action (Diff / Pop Stash)" })

    -- Stage / Apply Stash
    local function action_s()
        local item = M.navigator and M.navigator.get_current_item()
        if item and item.type == "stash_item" then
            action_stash_apply(item)
        else
            action_stage()
        end
    end
    vim.keymap.set({ "n", "v" }, "s", action_s, { buffer = buf, desc = "Stage file / Apply stash" })

    -- Unstage
    vim.keymap.set({ "n", "v" }, "u", action_unstage, { buffer = buf, desc = "Unstage file / selection" })

    -- Stage All / Apply Stash
    vim.keymap.set("n", "a", function()
        local item = M.navigator and M.navigator.get_current_item()
        if item and item.type == "stash_item" then
            action_stash_apply(item)
        else
            git.actions.stage_all(function(err)
                if err then vim.notify("Stage all error: " .. err, vim.log.levels.ERROR) end
                M.refresh()
            end)
        end
    end, { buffer = buf, desc = "Stage all changes / Apply stash" })

    vim.keymap.set("n", "U", function()
        git.actions.unstage_all(function(err)
            if err then vim.notify("Unstage all error: " .. err, vim.log.levels.ERROR) end
            M.refresh()
        end)
    end, { buffer = buf, desc = "Unstage all changes" })

    -- Discard / Drop Stash
    vim.keymap.set("n", "X", action_discard, { buffer = buf, desc = "Discard changes / Drop stash" })

    -- Commit assistant
    vim.keymap.set("n", "c", function()
        local item = M.navigator and M.navigator.get_current_item()
        if item and item.type == "commit_item" then
            action_commit_cherry_pick(item)
        else
            require("ktec-git.views.commit").open({
                on_commit = function()
                    M.refresh()
                end,
            })
        end
    end, { buffer = buf, desc = "Commit assistant / Cherry-pick" })

    -- Amend commit
    vim.keymap.set("n", "A", function()
        require("ktec-git.views.commit").open({
            amend = true,
            on_commit = function()
                M.refresh()
            end,
        })
    end, { buffer = buf, desc = "Amend commit" })

    -- Stash changes
    vim.keymap.set("n", "z", action_stash_create, { buffer = buf, desc = "Stash changes" })
    vim.keymap.set("n", "Z", action_stash_create, { buffer = buf, desc = "Stash changes" })

    -- Branch manager
    vim.keymap.set("n", "b", function()
        require("ktec-git.views.branch").open({
            on_change = function()
                M.refresh()
            end,
        })
    end, { buffer = buf, desc = "Open Branch Manager" })

    -- Push to remote
    vim.keymap.set("n", "P", function()
        vim.notify("Pushing to remote...", vim.log.levels.INFO, { title = "Ktec-Git" })
        git.actions.push(function(err)
            if err then
                vim.notify("Push error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
            else
                vim.notify("Successfully pushed to remote!", vim.log.levels.INFO, { title = "Ktec-Git" })
            end
            M.refresh()
        end)
    end, { buffer = buf, desc = "Push to remote" })

    -- Force push with lease
    vim.keymap.set("n", "F", action_force_push, { buffer = buf, desc = "Force push (with lease)" })

    -- Pull from remote / Pop Stash
    vim.keymap.set("n", "p", function()
        local item = M.navigator and M.navigator.get_current_item()
        if item and item.type == "stash_item" then
            action_stash_pop(item)
            return
        end
        vim.notify("Pulling from remote (rebase)...", vim.log.levels.INFO, { title = "Ktec-Git" })
        git.actions.pull(function(err)
            if err then
                vim.notify("Pull error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
            else
                vim.notify("Successfully pulled changes!", vim.log.levels.INFO, { title = "Ktec-Git" })
            end
            M.refresh()
        end)
    end, { buffer = buf, desc = "Pull from remote / Pop stash" })

    -- Fetch from remotes
    vim.keymap.set("n", "f", function()
        vim.notify("Fetching all remotes...", vim.log.levels.INFO, { title = "Ktec-Git" })
        git.actions.fetch(function(err)
            if err then
                vim.notify("Fetch error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
            else
                vim.notify("Fetched all remotes successfully!", vim.log.levels.INFO, { title = "Ktec-Git" })
            end
            M.refresh()
        end)
    end, { buffer = buf, desc = "Fetch all remotes" })

    -- Commit actions
    vim.keymap.set("n", "t", function()
        local item = M.navigator and M.navigator.get_current_item()
        action_commit_revert(item)
    end, { buffer = buf, desc = "Revert commit" })

    vim.keymap.set("n", "R", function()
        local item = M.navigator and M.navigator.get_current_item()
        action_commit_reset(item)
    end, { buffer = buf, desc = "Reset to commit" })

    vim.keymap.set("n", "y", function()
        local item = M.navigator and M.navigator.get_current_item()
        action_commit_yank(item)
    end, { buffer = buf, desc = "Yank commit hash" })

    -- File git log
    vim.keymap.set("n", "L", function()
        local item = M.navigator and M.navigator.get_current_item()
        if item and item.path then
            require("snacks").lazygit.log_file({ file = item.path })
        else
            vim.notify("No file selected for log", vim.log.levels.WARN, { title = "Ktec-Git" })
        end
    end, { buffer = buf, desc = "View file log" })

    -- Refresh
    vim.keymap.set("n", "r", function()
        M.refresh(function()
            vim.notify("Dashboard refreshed", vim.log.levels.INFO, { title = "Ktec-Git" })
        end)
    end, { buffer = buf, desc = "Refresh dashboard" })

    -- Visual Git Graph Studio
    vim.keymap.set("n", "G", function()
        require("ktec-git.views.graph").open()
    end, { buffer = buf, desc = "Open Git Graph Studio" })

    -- Help cheat sheet
    vim.keymap.set("n", "?", function()
        require("ktec-git.views.help").open()
    end, { buffer = buf, desc = "Toggle Help & Keymap Palette" })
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

    -- Attach navigation with live preview callback
    M.navigator = ui.navigator.attach(layout.left_win, layout.left_buf, M.left_renderer, function(item)
        render_preview(item)
    end)
    setup_keymaps(layout.left_buf)

    M.refresh(function()
        if M.navigator then
            local item = M.navigator.get_current_item()
            render_preview(item)
        end
    end)
end

return M
