-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Floating window & buffer manager
-- ─────────────────────────────────────────────────────────────────────────────

local highlights = require("ktec-git.ui.highlights")

local M = {}

--- Calculate centered floating window dimensions
--- @param width_ratio? number (0.1 to 1.0)
--- @param height_ratio? number (0.1 to 1.0)
--- @return table (width, height, row, col)
function M.calculate_dimensions(width_ratio, height_ratio)
    local total_cols = vim.o.columns
    local total_lines = vim.o.lines

    width_ratio = width_ratio or 0.88
    height_ratio = height_ratio or 0.82

    local width = math.floor(total_cols * width_ratio)
    local height = math.floor(total_lines * height_ratio)

    local col = math.floor((total_cols - width) / 2)
    local row = math.floor((total_lines - height) / 2) - 1
    if row < 0 then row = 0 end

    return {
        width = width,
        height = height,
        row = row,
        col = col,
    }
end

--- Create a styled floating window and scratch buffer
--- @param opts? table (title, width, height, enter, border, filetype)
--- @return number win, number buf
function M.create(opts)
    opts = opts or {}
    highlights.setup()

    local dims = M.calculate_dimensions(opts.width_ratio or opts.width, opts.height_ratio or opts.height)
    if type(opts.width) == "number" and opts.width > 1 then dims.width = opts.width end
    if type(opts.height) == "number" and opts.height > 1 then dims.height = opts.height end
    if type(opts.col) == "number" then dims.col = opts.col end
    if type(opts.row) == "number" then dims.row = opts.row end

    local buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].swapfile = false
    if opts.filetype then
        vim.bo[buf].filetype = opts.filetype
    end

    local win_config = {
        relative = "editor",
        width = dims.width,
        height = dims.height,
        row = dims.row,
        col = dims.col,
        border = opts.border or "rounded",
        title = opts.title and ("  " .. opts.title .. "  ") or nil,
        title_pos = opts.title and (opts.title_pos or "center") or nil,
        footer = opts.footer and ("  " .. opts.footer .. "  ") or nil,
        footer_pos = opts.footer and (opts.footer_pos or "center") or nil,
        style = "minimal",
        zindex = opts.zindex or 50,
    }

    local enter = opts.enter == nil and true or opts.enter
    local win = vim.api.nvim_open_win(buf, enter, win_config)

    -- Window options
    vim.wo[win].winhighlight = "Normal:KtecGitNormal,FloatBorder:KtecGitBorder,FloatTitle:KtecGitTitle,FloatFooter:KtecGitBorder"
    vim.wo[win].cursorline = true
    vim.wo[win].wrap = false
    vim.wo[win].number = false
    vim.wo[win].relativenumber = false
    vim.wo[win].signcolumn = "no"
    vim.wo[win].foldcolumn = "0"

    -- Easy exit keymaps
    if opts.auto_close ~= false then
        local close_fn = function()
            if vim.api.nvim_win_is_valid(win) then
                vim.api.nvim_win_close(win, true)
            end
            if opts.on_close then
                opts.on_close()
            end
        end

        vim.keymap.set("n", "q", close_fn, { buffer = buf, silent = true, desc = "Close Ktec-Git" })
        vim.keymap.set("n", "<Esc>", close_fn, { buffer = buf, silent = true, desc = "Close Ktec-Git" })
    end

    return win, buf
end

return M
