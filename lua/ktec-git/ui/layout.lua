-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Responsive Multi-Pane Floating Layout Manager
-- ─────────────────────────────────────────────────────────────────────────────

local window = require("ktec-git.ui.window")

local M = {}

--- Calculate responsive pane geometry depending on terminal dimensions
--- @param opts table
--- @return table geom
local function calculate_geometry(opts)
    local width_ratio = opts.width_ratio or 0.92
    local height_ratio = opts.height_ratio or 0.86
    local dims = window.calculate_dimensions(width_ratio, height_ratio)

    local is_wide = vim.o.columns >= 105

    if is_wide then
        -- Side-by-side dual pane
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

        return {
            is_wide = true,
            left = {
                width = left_width,
                height = dims.height,
                row = dims.row,
                col = dims.col,
            },
            right = {
                width = right_width,
                height = dims.height,
                row = dims.row,
                col = dims.col + left_width + 1,
            },
        }
    else
        -- Stacked adaptive pane for narrow/portrait displays
        local left_height = math.floor((dims.height - 1) * 0.48)
        local right_height = dims.height - left_height - 1

        return {
            is_wide = false,
            left = {
                width = dims.width,
                height = left_height,
                row = dims.row,
                col = dims.col,
            },
            right = {
                width = dims.width,
                height = right_height,
                row = dims.row + left_height + 1,
                col = dims.col,
            },
        }
    end
end

--- Create a synchronized, auto-resizing dual-pane layout
--- @param opts? table (title, left_ratio, left_title, right_title, on_close)
--- @return table layout { left_win, left_buf, right_win, right_buf, close, resize }
function M.create_dual_pane(opts)
    opts = opts or {}
    local geom = calculate_geometry(opts)

    -- Left Pane
    local left_win, left_buf = window.create({
        width = geom.left.width,
        height = geom.left.height,
        row = geom.left.row,
        col = geom.left.col,
        title = opts.left_title or opts.title or "Ktec-Git",
        enter = true,
        auto_close = false,
    })

    -- Right Pane
    local right_win, right_buf = window.create({
        width = geom.right.width,
        height = geom.right.height,
        row = geom.right.row,
        col = geom.right.col,
        title = opts.right_title or "Preview",
        enter = false,
        auto_close = false,
    })

    local augroup_id = vim.api.nvim_create_augroup("KtecGitLayout_" .. left_win, { clear = true })

    --- Dynamically resize windows on terminal change
    local function resize()
        if not vim.api.nvim_win_is_valid(left_win) or not vim.api.nvim_win_is_valid(right_win) then
            return
        end
        local new_geom = calculate_geometry(opts)

        vim.api.nvim_win_set_config(left_win, {
            width = new_geom.left.width,
            height = new_geom.left.height,
            row = new_geom.left.row,
            col = new_geom.left.col,
        })

        vim.api.nvim_win_set_config(right_win, {
            width = new_geom.right.width,
            height = new_geom.right.height,
            row = new_geom.right.row,
            col = new_geom.right.col,
        })
    end

    -- Listen to VimResized
    vim.api.nvim_create_autocmd("VimResized", {
        group = augroup_id,
        callback = function()
            resize()
        end,
    })

    local is_closing = false
    local function close()
        if is_closing then return end
        is_closing = true

        pcall(vim.api.nvim_del_augroup_by_id, augroup_id)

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
        resize = resize,
    }
end

return M
