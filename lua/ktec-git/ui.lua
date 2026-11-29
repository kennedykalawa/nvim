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

--- Render an intelligent multi-row visual action bar at the bottom of a view
--- @param r table Renderer instance
--- @param actions table[] Array of `{ key = "s", label = "Stage" }` or grouped categories
--- @param opts? table { max_width?: number, header?: string }
function M.render_action_bar(r, actions, opts)
    opts = opts or {}
    local max_width = opts.max_width or 46
    r:add_empty()

    local header = opts.header or "── ACTIONS & SHORTCUTS ──────────────────────────────"
    r:add_line({ { text = " " .. header, hl = "Comment" } })

    -- Check if actions are pre-grouped
    if actions[1] and actions[1].category then
        for _, grp in ipairs(actions) do
            local spans = {
                { text = string.format(" %-9s ", grp.category .. ":"), hl = "Comment" },
            }
            for _, act in ipairs(grp.items) do
                table.insert(spans, { text = "[" .. act.key .. "]", hl = "KtecGitKey" })
                table.insert(spans, { text = " " .. act.label .. "  ", hl = "KtecGitAction" })
            end
            r:add_line(spans, { type = "action_bar" })
        end
    else
        -- Intelligent auto-wrap into balanced rows
        local current_row = { { text = " ", hl = "Normal" } }
        local cur_len = 1

        for _, act in ipairs(actions) do
            local item_str = "[" .. act.key .. "] " .. act.label .. "  "
            if cur_len + #item_str > max_width and #current_row > 1 then
                r:add_line(current_row, { type = "action_bar" })
                current_row = { { text = " ", hl = "Normal" } }
                cur_len = 1
            end
            table.insert(current_row, { text = "[" .. act.key .. "]", hl = "KtecGitKey" })
            table.insert(current_row, { text = " " .. act.label .. "  ", hl = "KtecGitAction" })
            cur_len = cur_len + #item_str
        end

        if #current_row > 1 then
            r:add_line(current_row, { type = "action_bar" })
        end
    end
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
