-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Branch & Remote Management View
-- ─────────────────────────────────────────────────────────────────────────────

local git = require("ktec-git.git")
local ui  = require("ktec-git.ui")

local M = {
    win = nil,
    buf = nil,
    renderer = nil,
    navigator = nil,
    on_change = nil,
}

--- Render local and remote branch sections
--- @param branch_data table
local function render_branches(branch_data)
    local r = M.renderer
    if not r then return end
    r:clear()

    -- 1. Local branches
    local locals = branch_data.locals or {}
    r:add_line({
        { text = " 🌿 LOCAL BRANCHES (" .. #locals .. ")", hl = "KtecGitHeader" },
    }, { type = "local_header" })

    for _, b in ipairs(locals) do
        local spans = {}
        if b.is_current then
            table.insert(spans, { text = " * ", hl = "KtecGitBranch" })
            table.insert(spans, { text = b.name, hl = "KtecGitBranch" })
            table.insert(spans, { text = " (HEAD)", hl = "KtecGitKey" })
        else
            table.insert(spans, { text = "   ", hl = "Normal" })
            table.insert(spans, { text = b.name, hl = "Normal" })
        end

        if b.ahead > 0 or b.behind > 0 then
            local track = {}
            if b.ahead > 0 then table.insert(track, "↑" .. b.ahead) end
            if b.behind > 0 then table.insert(track, "↓" .. b.behind) end
            table.insert(spans, { text = " [" .. table.concat(track, " ") .. "]", hl = "KtecGitAhead" })
        end

        if b.subject and b.subject ~= "" then
            table.insert(spans, { text = " • " .. b.subject, hl = "Comment" })
        end

        r:add_line(spans, {
            type = "local_branch",
            name = b.name,
            is_current = b.is_current,
        })
    end
    r:add_empty()

    -- 2. Remote branches
    local remotes = branch_data.remotes or {}
    if #remotes > 0 then
        r:add_line({
            { text = " 🌐 REMOTE BRANCHES (" .. #remotes .. ")", hl = "KtecGitHeader" },
        }, { type = "remote_header" })

        for _, b in ipairs(remotes) do
            r:add_line({
                { text = "   " .. b.name, hl = "Comment" },
                { text = b.subject and (" • " .. b.subject) or "", hl = "Comment" },
            }, {
                type = "remote_branch",
                name = b.name,
            })
        end
        r:add_empty()
    end

    -- Footer Actions
    ui.render_action_bar(r, {
        { key = "<CR>", label = "Checkout" },
        { key = "n", label = "New Branch" },
        { key = "d", label = "Delete" },
        { key = "D", label = "Force Delete" },
        { key = "m", label = "Merge" },
        { key = "r", label = "Rename" },
        { key = "q", label = "Quit" },
    })

    r:render()
end

--- Refresh the branch manager buffer
--- @param cb? function
function M.refresh(cb)
    if not M.win or not vim.api.nvim_win_is_valid(M.win) then return end

    git.branch.list(function(err, data)
        if err then
            vim.notify("Branch error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
            return
        end
        render_branches(data)
        if cb then cb() end
    end)
end

--- Open the Branch Manager modal
--- @param opts? table (on_change = function)
function M.open(opts)
    opts = opts or {}
    M.on_change = opts.on_change

    local win, buf = ui.window.create({
        title = "Branch Manager",
        width_ratio = 0.70,
        height_ratio = 0.60,
        on_close = function()
            M.win = nil
            M.buf = nil
            M.renderer = nil
            M.navigator = nil
            if M.on_change then M.on_change() end
        end,
    })

    M.win = win
    M.buf = buf
    M.renderer = ui.renderer.new(buf)
    M.navigator = ui.navigator.attach(win, buf, M.renderer)

    M.refresh()
end

return M
