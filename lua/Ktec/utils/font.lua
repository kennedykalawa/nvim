-- ─────────────────────────────────────────────────────────────────────────────
-- Ktec: Terminal and GUI Font Size Scaling Manager
-- ─────────────────────────────────────────────────────────────────────────────

local M = {
    current_offset = 0,
}

--- Send font resize escape sequence or trigger terminal command
--- @param delta number (+1, -1, 0)
function M.adjust(delta)
    if delta == 0 then
        M.current_offset = 0
    else
        M.current_offset = M.current_offset + delta
    end

    -- 1. Neovide / GUI Neovim
    if vim.o.guifont and vim.o.guifont ~= "" then
        local font, size_str = vim.o.guifont:match("^(.-):h(%d+)")
        if font and size_str then
            local new_size = delta == 0 and 14 or math.max(6, tonumber(size_str) + delta)
            vim.o.guifont = string.format("%s:h%d", font, new_size)
            vim.notify(string.format("Font Size: %dpt (%s)", new_size, font), vim.log.levels.INFO, { title = "Font Scaling" })
            return
        end
    end

    -- 2. Kitty Terminal
    if vim.fn.executable("kitty") == 1 then
        local kitty_arg = delta > 0 and "+1" or (delta < 0 and "-1" or "0")
        vim.fn.jobstart({ "kitty", "@", "set-font-size", "--", kitty_arg }, {
            on_exit = function(_, exit_code)
                if exit_code == 0 then
                    local label = delta == 0 and "Reset" or (delta > 0 and ("+" .. M.current_offset) or tostring(M.current_offset))
                    vim.notify("Kitty Font Scale: " .. label, vim.log.levels.INFO, { title = "Font Scaling" })
                else
                    -- Fallback: Terminal escape code
                    local seq = delta > 0 and "\27]50;SetFontSize=inc=1\7"
                        or (delta < 0 and "\27]50;SetFontSize=dec=1\7" or "\27]50;SetFontSize=reset\7")
                    pcall(vim.api.nvim_chan_send, 2, seq)
                end
            end,
        })
        return
    end

    -- 3. Standard terminal escape sequence fallback
    local seq = delta > 0 and "\27]50;SetFontSize=inc=1\7"
        or (delta < 0 and "\27]50;SetFontSize=dec=1\7" or "\27]50;SetFontSize=reset\7")
    pcall(vim.api.nvim_chan_send, 2, seq)
    vim.notify("Adjusted terminal font scale", vim.log.levels.INFO, { title = "Font Scaling" })
end

function M.increase()
    M.adjust(1)
end

function M.decrease()
    M.adjust(-1)
end

function M.reset()
    M.adjust(0)
end

function M.setup()
    -- User commands
    vim.api.nvim_create_user_command("FontSizeUp", M.increase, { desc = "Increase terminal / GUI font size" })
    vim.api.nvim_create_user_command("FontSizeDown", M.decrease, { desc = "Decrease terminal / GUI font size" })
    vim.api.nvim_create_user_command("FontSizeReset", M.reset, { desc = "Reset terminal / GUI font size" })

    -- Keymaps
    vim.keymap.set({ "n", "v" }, "<C-=>", M.increase, { desc = "Font size: increase" })
    vim.keymap.set({ "n", "v" }, "<C-+>", M.increase, { desc = "Font size: increase" })
    vim.keymap.set({ "n", "v" }, "<C-->", M.decrease, { desc = "Font size: decrease" })
    vim.keymap.set({ "n", "v" }, "<C-0>", M.reset,    { desc = "Font size: reset" })
end

return M
