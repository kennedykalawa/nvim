-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Unified UI subsystem facade
-- ─────────────────────────────────────────────────────────────────────────────

local highlights = require("ktec-git.ui.highlights")
local window     = require("ktec-git.ui.window")
local renderer   = require("ktec-git.ui.renderer")
local navigator  = require("ktec-git.ui.navigator")
local layout     = require("ktec-git.ui.layout")

local M = {
    highlights = highlights,
    window     = window,
    renderer   = renderer,
    navigator  = navigator,
    layout     = layout,
}

--- Render a visual action bar at the bottom of a view
--- @param r table Renderer instance
--- @param actions table[] Array of `{ key = "s", label = "Stage" }`
function M.render_action_bar(r, actions)
    r:add_empty()
    local spans = {
        { text = "  ", hl = "Normal" },
    }

    for i, action in ipairs(actions) do
        table.insert(spans, { text = "[" .. action.key .. "]", hl = "KtecGitKey" })
        table.insert(spans, { text = " " .. action.label, hl = "KtecGitAction" })
        if i < #actions then
            table.insert(spans, { text = "  ", hl = "Normal" })
        end
    end

    r:add_line(spans, { type = "action_bar" })
end

--- Format top banner title with branch and ahead/behind counts
--- @param repo_name string
--- @param branch_name string
--- @param ahead? number
--- @param behind? number
--- @return string title
function M.format_title(repo_name, branch_name, ahead, behind)
    local title = string.format("Ktec-Git • %s •  %s", repo_name or "repo", branch_name or "main")
    local parts = {}
    if ahead and ahead > 0 then
        table.insert(parts, string.format("↑%d", ahead))
    end
    if behind and behind > 0 then
        table.insert(parts, string.format("↓%d", behind))
    end

    if #parts > 0 then
        title = title .. string.format(" (%s)", table.concat(parts, " "))
    end
    return title
end

return M
