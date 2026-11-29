-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Cursor tracking and section navigation
-- ─────────────────────────────────────────────────────────────────────────────

local M = {}

--- Attach cursor tracking and navigation helpers to a window/buffer
--- @param win number
--- @param buf number
--- @param renderer table
--- @param on_change? function Callback when selected item changes `(item, line_idx)`
--- @return table navigator
function M.attach(win, buf, renderer, on_change)
    local last_line = -1

    local function get_current_item()
        if not vim.api.nvim_win_is_valid(win) then return nil end
        local cursor = vim.api.nvim_win_get_cursor(win)
        local line_idx = cursor[1]
        return renderer:get_line_data(line_idx), line_idx
    end

    local function get_selected_range()
        local mode = vim.fn.mode()
        if mode == "v" or mode == "V" or mode == "\22" then
            local vstart = vim.fn.getpos("v")[2]
            local vend = vim.fn.getpos(".")[2]
            if vstart > vend then vstart, vend = vend, vstart end

            local items = {}
            for l = vstart, vend do
                local item = renderer:get_line_data(l)
                if item and item.path then
                    table.insert(items, item)
                end
            end
            return items
        else
            local item = get_current_item()
            return item and item.path and { item } or {}
        end
    end

    -- Section jump: find next/prev line whose metadata type ends with '_header'
    local function jump_section(direction)
        local cursor = vim.api.nvim_win_get_cursor(win)
        local cur_line = cursor[1]
        local total_lines = vim.api.nvim_buf_line_count(buf)

        local step = (direction == "next") and 1 or -1
        local target = cur_line + step

        while target >= 1 and target <= total_lines do
            local meta = renderer:get_line_data(target)
            if meta and meta.type and meta.type:find("_header$") then
                vim.api.nvim_win_set_cursor(win, { target, 0 })
                return
            end
            target = target + step
        end
    end

    vim.keymap.set("n", "}", function() jump_section("next") end, { buffer = buf, desc = "Next section" })
    vim.keymap.set("n", "{", function() jump_section("prev") end, { buffer = buf, desc = "Previous section" })
    vim.keymap.set("n", "<C-j>", function() jump_section("next") end, { buffer = buf, desc = "Next section" })
    vim.keymap.set("n", "<C-k>", function() jump_section("prev") end, { buffer = buf, desc = "Previous section" })

    -- Cursor movement tracking (debounced)
    if on_change then
        local timer = vim.uv.new_timer()
        vim.api.nvim_create_autocmd("CursorMoved", {
            buffer = buf,
            callback = function()
                if not vim.api.nvim_win_is_valid(win) then return end
                local cur_line = vim.api.nvim_win_get_cursor(win)[1]
                if cur_line ~= last_line then
                    last_line = cur_line
                    timer:stop()
                    timer:start(50, 0, vim.schedule_wrap(function()
                        if vim.api.nvim_win_is_valid(win) then
                            local item, line = get_current_item()
                            on_change(item, line)
                        end
                    end))
                end
            end,
        })
    end

    return {
        get_current_item = get_current_item,
        get_selected_range = get_selected_range,
        jump_section = jump_section,
    }
end

return M
