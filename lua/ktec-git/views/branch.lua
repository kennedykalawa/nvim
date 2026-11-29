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
        { key = "?", label = "Help" },
        { key = "q", label = "Quit" },
    })

    r:render()
end

--- Handle checking out the selected branch
local function action_checkout()
    if not M.navigator then return end
    local item = M.navigator.get_current_item()
    if not item or not item.name then
        vim.notify("No branch selected", vim.log.levels.WARN, { title = "Ktec-Git" })
        return
    end

    if item.is_current then
        vim.notify("Already on branch: " .. item.name, vim.log.levels.INFO, { title = "Ktec-Git" })
        return
    end

    git.branch.checkout(item.name, function(err)
        if err then
            vim.notify("Checkout error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
        else
            vim.notify("Switched to branch: " .. item.name, vim.log.levels.INFO, { title = "Ktec-Git" })
            if M.win and vim.api.nvim_win_is_valid(M.win) then
                vim.api.nvim_win_close(M.win, true)
            end
        end
    end)
end

--- Handle creating a new branch
local function action_create()
    vim.ui.input({ prompt = "New branch name: " }, function(name)
        if not name or vim.trim(name) == "" then return end
        name = vim.trim(name)

        git.branch.create(name, nil, function(err)
            if err then
                vim.notify("Create branch error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
            else
                vim.notify("Created and checked out: " .. name, vim.log.levels.INFO, { title = "Ktec-Git" })
                if M.win and vim.api.nvim_win_is_valid(M.win) then
                    vim.api.nvim_win_close(M.win, true)
                end
            end
        end)
    end)
end

--- Handle deleting a local branch
--- @param force boolean
local function action_delete(force)
    if not M.navigator then return end
    local item = M.navigator.get_current_item()
    if not item or not item.name or item.type ~= "local_branch" then
        vim.notify("Select a local branch to delete", vim.log.levels.WARN, { title = "Ktec-Git" })
        return
    end

    if item.is_current then
        vim.notify("Cannot delete currently checked out branch!", vim.log.levels.ERROR, { title = "Ktec-Git" })
        return
    end

    local prompt = string.format("%sDelete branch '%s'?", force and "FORCE " or "", item.name)
    vim.ui.select({ "Yes, delete branch", "Cancel" }, { prompt = prompt }, function(choice)
        if choice == "Yes, delete branch" then
            git.branch.delete(item.name, force, function(err)
                if err then
                    vim.notify("Delete branch error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
                else
                    vim.notify("Deleted branch: " .. item.name, vim.log.levels.INFO, { title = "Ktec-Git" })
                    M.refresh()
                end
            end)
        end
    end)
end

--- Handle merging selected branch into current HEAD
local function action_merge()
    if not M.navigator then return end
    local item = M.navigator.get_current_item()
    if not item or not item.name then
        vim.notify("No branch selected", vim.log.levels.WARN, { title = "Ktec-Git" })
        return
    end

    if item.is_current then
        vim.notify("Cannot merge branch into itself!", vim.log.levels.ERROR, { title = "Ktec-Git" })
        return
    end

    local prompt = string.format("Merge '%s' into HEAD?", item.name)
    vim.ui.select({ "Yes, merge branch", "Cancel" }, { prompt = prompt }, function(choice)
        if choice == "Yes, merge branch" then
            git.branch.merge(item.name, function(err)
                if err then
                    vim.notify("Merge error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
                else
                    vim.notify("Merged " .. item.name .. " into HEAD", vim.log.levels.INFO, { title = "Ktec-Git" })
                    M.refresh()
                end
            end)
        end
    end)
end

--- Handle renaming the selected local branch
local function action_rename()
    if not M.navigator then return end
    local item = M.navigator.get_current_item()
    if not item or not item.name or item.type ~= "local_branch" then
        vim.notify("Select a local branch to rename", vim.log.levels.WARN, { title = "Ktec-Git" })
        return
    end

    vim.ui.input({ prompt = "Rename branch '" .. item.name .. "' to: ", default = item.name }, function(new_name)
        if not new_name or vim.trim(new_name) == "" or vim.trim(new_name) == item.name then return end
        new_name = vim.trim(new_name)
        git.branch.rename(item.name, new_name, function(err)
            if err then
                vim.notify("Rename branch error: " .. err, vim.log.levels.ERROR, { title = "Ktec-Git" })
            else
                vim.notify(string.format("Renamed branch '%s' to '%s'", item.name, new_name), vim.log.levels.INFO, { title = "Ktec-Git" })
                M.refresh()
            end
        end)
    end)
end

--- Setup keymaps on branch manager buffer
--- @param buf number
local function setup_keymaps(buf)
    vim.keymap.set("n", "<CR>", action_checkout, { buffer = buf, desc = "Checkout branch" })
    vim.keymap.set("n", "n",    action_create,   { buffer = buf, desc = "Create new branch" })
    vim.keymap.set("n", "d",    function() action_delete(false) end, { buffer = buf, desc = "Delete branch" })
    vim.keymap.set("n", "D",    function() action_delete(true) end,  { buffer = buf, desc = "Force delete branch" })
    vim.keymap.set("n", "m",    action_merge,    { buffer = buf, desc = "Merge branch into HEAD" })
    vim.keymap.set("n", "r",    action_rename,   { buffer = buf, desc = "Rename branch" })
    vim.keymap.set("n", "?",    function() require("ktec-git.views.help").open() end, { buffer = buf, desc = "Help" })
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
    setup_keymaps(buf)

    M.refresh()
end

return M
