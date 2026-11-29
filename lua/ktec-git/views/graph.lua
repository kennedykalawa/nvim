-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Visual Git Graph & Topology Studio
-- ─────────────────────────────────────────────────────────────────────────────

local git = require("ktec-git.git")
local ui  = require("ktec-git.ui")

local M = {
    active_layout = nil,
    left_renderer = nil,
    right_renderer = nil,
    navigator = nil,
    filter_query = nil,
}

local LANE_COLORS = {
    "KtecGitGraphLane1",
    "KtecGitGraphLane2",
    "KtecGitGraphLane3",
    "KtecGitGraphLane4",
    "KtecGitGraphLane5",
}

--- Highlight graph ASCII symbols with rotating lane colors
--- @param graph_str string
--- @return table spans
local function format_graph_spans(graph_str)
    local spans = {}
    local col_idx = 1
    for i = 1, #graph_str do
        local ch = graph_str:sub(i, i)
        if ch == "*" then
            table.insert(spans, { text = ch, hl = "KtecGitGraphHead" })
            col_idx = col_idx + 1
        elseif ch == "|" or ch == "/" or ch == "\\" or ch == "_" then
            local hl = LANE_COLORS[((col_idx - 1) % #LANE_COLORS) + 1]
            table.insert(spans, { text = ch, hl = hl })
            if ch == "/" or ch == "\\" then
                col_idx = col_idx + 1
            end
        else
            table.insert(spans, { text = ch, hl = "Comment" })
        end
    end
    return spans
end

--- Render graph lines and commit details into left buffer
--- @param entries table[]
local function render_graph_entries(entries)
    local r = M.left_renderer
    if not r then return end
    r:clear()

    local root = git.runner.get_root() or "repo"
    local repo_name = vim.fs.basename(root) or "repo"

    -- Title line
    r:add_line({
        { text = " 󰊢 GIT GRAPH & TOPOLOGY", hl = "KtecGitHeader" },
        { text = "  •  " .. repo_name, hl = "Comment" },
        { text = M.filter_query and (" (filter: " .. M.filter_query .. ")") or "", hl = "DiagnosticWarn" },
    }, { type = "header" })
    r:add_empty()

    if #entries == 0 then
        r:add_line({ { text = "   No commits found matching query", hl = "Comment" } })
        r:render()
        return
    end

    for _, entry in ipairs(entries) do
        if entry.is_commit then
            local spans = format_graph_spans(entry.graph or "* ")
            table.insert(spans, { text = " " .. entry.short_hash .. " ", hl = "KtecGitCommitHash" })

            -- Format refs (HEAD, branches, tags)
            if entry.refs then
                local ref_parts = vim.split(entry.refs, ",", { plain = true })
                for _, ref in ipairs(ref_parts) do
                    ref = vim.trim(ref)
                    if ref:find("HEAD") then
                        table.insert(spans, { text = "[" .. ref .. "] ", hl = "KtecGitGraphHead" })
                    elseif ref:find("^tag:") then
                        table.insert(spans, { text = "🏷 " .. ref:gsub("^tag:%s*", "") .. " ", hl = "KtecGitGraphTag" })
                    else
                        table.insert(spans, { text = " " .. ref .. " ", hl = "KtecGitGraphBranch" })
                    end
                end
            end

            table.insert(spans, { text = entry.subject, hl = "KtecGitCommitMsg" })
            table.insert(spans, { text = " (" .. entry.time_ago .. " by " .. entry.author .. ")", hl = "KtecGitCommitTime" })

            r:add_line(spans, {
                type = "graph_commit",
                hash = entry.hash,
                short_hash = entry.short_hash,
                subject = entry.subject,
                author = entry.author,
                refs = entry.refs,
            })
        else
            -- Routing line
            local spans = format_graph_spans(entry.graph or "")
            r:add_line(spans, { type = "graph_lane" })
        end
    end

    r:add_empty()
    ui.render_action_bar(r, {
        { key = "<CR>", label = "Diff" },
        { key = "y", label = "Yank Hash" },
        { key = "c", label = "Cherry-Pick" },
        { key = "t", label = "Revert" },
        { key = "R", label = "Reset" },
        { key = "b", label = "Branch Here" },
        { key = "/", label = "Filter" },
        { key = "r", label = "Refresh" },
        { key = "q", label = "Quit" },
    })

    r:render()
end

--- Render commit patch and metadata in preview pane
--- @param item table?
local function render_preview(item)
    local r = M.right_renderer
    if not r or not M.active_layout then return end
    r:clear()

    if not item or not item.hash then
        r:add_line({ { text = "  Select a commit on the graph to inspect", hl = "Comment" } })
        r:render()
        return
    end

    git.log.show(item.hash, function(err, stdout)
        if not r or not M.active_layout then return end
        r:clear()
        if err or not stdout or stdout == "" then
            r:add_line({ { text = "  Could not load commit details: " .. tostring(err), hl = "Comment" } })
            r:render()
            return
        end

        local lines = vim.split(stdout, "\n")
        for _, line in ipairs(lines) do
            local prefix = line:sub(1, 1)
            if prefix == "+" and not line:find("^%+%+%+") then
                r:add_line({ { text = line, hl = "KtecGitDiffAdd" } })
            elseif prefix == "-" and not line:find("^%-%-%-") then
                r:add_line({ { text = line, hl = "KtecGitDiffDelete" } })
            elseif line:find("^@@") then
                r:add_line({ { text = line, hl = "KtecGitDiffHeader" } })
            elseif line:find("^commit ") then
                r:add_line({ { text = line, hl = "KtecGitHeader" } })
            elseif line:find("^Author:") or line:find("^Date:") then
                r:add_line({ { text = line, hl = "KtecGitCommitAuthor" } })
            elseif line:find("^diff %-%-git") or line:find("^index ") then
                r:add_line({ { text = line, hl = "KtecGitDiffHunk" } })
            else
                r:add_line({ { text = line, hl = "Normal" } })
            end
        end
        r:render()
    end)
end

--- Refresh graph state from git
--- @param cb? function
function M.refresh(cb)
    if not M.active_layout then return end

    git.log.graph({ max_count = 80, query = M.filter_query }, function(err, entries)
        if err then
            vim.notify("Graph error: " .. err, vim.log.levels.ERROR, { title = "Git Graph" })
            return
        end

        render_graph_entries(entries or {})
        if cb then cb() end
    end)
end

--- Setup graph keymaps
--- @param buf number
local function setup_keymaps(buf)
    -- Enter opens diff or checkout
    vim.keymap.set("n", "<CR>", function()
        local item = M.navigator and M.navigator.get_current_item()
        if item and item.hash then
            render_preview(item)
        end
    end, { buffer = buf, desc = "Inspect commit" })

    -- Yank hash
    vim.keymap.set("n", "y", function()
        local item = M.navigator and M.navigator.get_current_item()
        if item and item.hash then
            vim.fn.setreg("+", item.hash)
            vim.notify("Copied commit hash: " .. item.short_hash, vim.log.levels.INFO, { title = "Git Graph" })
        end
    end, { buffer = buf, desc = "Yank commit hash" })

    -- Cherry pick
    vim.keymap.set("n", "c", function()
        local item = M.navigator and M.navigator.get_current_item()
        if item and item.hash then
            git.actions.cherry_pick(item.hash, function(err)
                if err then vim.notify("Cherry-pick error: " .. err, vim.log.levels.ERROR, { title = "Git Graph" })
                else vim.notify("Cherry-picked " .. item.short_hash, vim.log.levels.INFO, { title = "Git Graph" }) M.refresh() end
            end)
        end
    end, { buffer = buf, desc = "Cherry-pick commit" })

    -- Revert
    vim.keymap.set("n", "t", function()
        local item = M.navigator and M.navigator.get_current_item()
        if item and item.hash then
            vim.ui.select({ "Yes, revert " .. item.short_hash, "Cancel" }, {
                prompt = "Revert commit " .. item.short_hash .. " (" .. item.subject .. ")?",
            }, function(choice)
                if choice and choice:find("^Yes") then
                    git.actions.revert(item.hash, function(err)
                        if err then vim.notify("Revert error: " .. err, vim.log.levels.ERROR, { title = "Git Graph" })
                        else vim.notify("Reverted " .. item.short_hash, vim.log.levels.INFO, { title = "Git Graph" }) M.refresh() end
                    end)
                end
            end)
        end
    end, { buffer = buf, desc = "Revert commit" })

    -- Reset
    vim.keymap.set("n", "R", function()
        local item = M.navigator and M.navigator.get_current_item()
        if item and item.hash then
            vim.ui.select({
                "Soft: keep changes staged",
                "Mixed: keep changes unstaged",
                "Hard: discard all working changes",
                "Cancel",
            }, { prompt = "Reset to " .. item.short_hash .. " (" .. item.subject .. "):" }, function(choice)
                if not choice or choice == "Cancel" then return end
                local mode = choice:match("^(%w+):"):lower()
                git.actions.reset(item.hash, mode, function(err)
                    if err then vim.notify("Reset error: " .. err, vim.log.levels.ERROR, { title = "Git Graph" })
                    else vim.notify("Reset (" .. mode .. ") to " .. item.short_hash .. " done!", vim.log.levels.INFO, { title = "Git Graph" }) M.refresh() end
                end)
            end)
        end
    end, { buffer = buf, desc = "Reset to commit" })

    -- Create branch at commit
    vim.keymap.set("n", "b", function()
        local item = M.navigator and M.navigator.get_current_item()
        if not item or not item.hash then return end
        vim.ui.input({ prompt = "New branch name at " .. item.short_hash .. ": " }, function(name)
            if not name or name == "" then return end
            git.branch.create(name, item.hash, function(err)
                if err then vim.notify("Branch create error: " .. err, vim.log.levels.ERROR, { title = "Git Graph" })
                else vim.notify("Created branch: " .. name .. " at " .. item.short_hash, vim.log.levels.INFO, { title = "Git Graph" }) M.refresh() end
            end)
        end)
    end, { buffer = buf, desc = "Create branch here" })

    -- Filter query
    vim.keymap.set("n", "/", function()
        vim.ui.input({ prompt = "Filter graph commits (blank to clear): ", default = M.filter_query or "" }, function(input)
            M.filter_query = (input and input ~= "") and input or nil
            M.refresh()
        end)
    end, { buffer = buf, desc = "Filter graph commits" })

    -- Refresh
    vim.keymap.set("n", "r", function()
        M.refresh(function()
            vim.notify("Git graph refreshed", vim.log.levels.INFO, { title = "Git Graph" })
        end)
    end, { buffer = buf, desc = "Refresh graph" })
end

--- Open Git Graph Studio View
function M.open()
    if M.active_layout then
        M.refresh()
        return
    end

    local layout = ui.layout.create_dual_pane({
        left_title = "Git Graph",
        right_title = "Commit Patch & Details",
        left_ratio = 0.52,
        on_close = function()
            M.active_layout = nil
            M.left_renderer = nil
            M.right_renderer = nil
            M.navigator = nil
            M.filter_query = nil
        end,
    })

    M.active_layout = layout
    M.left_renderer = ui.renderer.new(layout.left_buf)
    M.right_renderer = ui.renderer.new(layout.right_buf)

    M.navigator = ui.navigator.attach({
        buf = layout.left_buf,
        win = layout.left_win,
        renderer = M.left_renderer,
        on_change = function(item)
            render_preview(item)
        end,
    })

    setup_keymaps(layout.left_buf)
    M.refresh()
end

return M
