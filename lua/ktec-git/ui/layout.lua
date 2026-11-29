-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Multi-pane floating layout manager
-- ─────────────────────────────────────────────────────────────────────────────

local window = require("ktec-git.ui.window")

local M = {}

--- Create a synchronized dual-pane layout (Left: Control/List, Right: Preview/Diff)
--- @param opts? table (title, left_ratio, left_title, right_title, on_close)
--- @return table layout { left_win, left_buf, right_win, right_buf, close }
function M.create_dual_pane(opts)
    opts = opts or {}
    local dims = window.calculate_dimensions(opts.width_ratio or 0.90, opts.height_ratio or 0.84)

    local left_ratio = opts.left_ratio or 0.44
    local left_width = math.floor(dims.width * left_ratio)
    if dims.width >= 90 and left_width < 45 then
        left_width = 45
    end
    local right_width = dims.width - left_width - 1
    if right_width < 30 and dims.width >= 75 then
        right_width = 30
        left_width = dims.width - right_width - 1
    end
    if right_width < 20 then right_width = 20 end

    -- Left Pane
    local left_win, left_buf = window.create({
        width = left_width,
        height = dims.height,
        row = dims.row,
        col = dims.col,
        title = opts.left_title or opts.title or "Ktec-Git",
        enter = true,
        auto_close = false,
    })

    -- Right Pane
    local right_win, right_buf = window.create({
        width = right_width,
        height = dims.height,
        row = dims.row,
        col = dims.col + left_width + 1,
        title = opts.right_title or "Preview",
        enter = false,
        auto_close = false,
    })

    local is_closing = false
    local function close()
        if is_closing then return end
        is_closing = true

        if vim.api.nvim_win_is_valid(left_win) then
            vim.api.nvim_win_close(left_win, true)
        end
        if vim.api.nvim_win_is_valid(right_win) then
            vim.api.nvim_win_close(right_win, true)
        end

        if opts.on_close then
            opts.on_close()
        end
    end

    -- Close both on q or Esc from either window
    for _, buf in ipairs({ left_buf, right_buf }) do
        vim.keymap.set("n", "q", close, { buffer = buf, silent = true, desc = "Close layout" })
        vim.keymap.set("n", "<Esc>", close, { buffer = buf, silent = true, desc = "Close layout" })
    end

    -- Tab toggles focus between left and right panes
    vim.keymap.set("n", "<Tab>", function()
        local cur_win = vim.api.nvim_get_current_win()
        if cur_win == left_win and vim.api.nvim_win_is_valid(right_win) then
            vim.api.nvim_set_current_win(right_win)
        elseif cur_win == right_win and vim.api.nvim_win_is_valid(left_win) then
            vim.api.nvim_set_current_win(left_win)
        end
    end, { buffer = left_buf, desc = "Switch pane" })

    vim.keymap.set("n", "<Tab>", function()
        if vim.api.nvim_win_is_valid(left_win) then
            vim.api.nvim_set_current_win(left_win)
        end
    end, { buffer = right_buf, desc = "Switch pane" })

    return {
        left_win = left_win,
        left_buf = left_buf,
        right_win = right_win,
        right_buf = right_buf,
        close = close,
    }
end

return M
