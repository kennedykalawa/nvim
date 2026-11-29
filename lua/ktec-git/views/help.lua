-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Quick Actions & Keymaps Help Palette
-- ─────────────────────────────────────────────────────────────────────────────

local ui = require("ktec-git.ui")

local M = {
    win = nil,
    buf = nil,
}

local HELP_SECTIONS = {
    {
        title = "󰈚 NAVIGATION",
        items = {
            { key = "j / k", desc = "Move cursor up / down through items" },
            { key = "gg / G", desc = "Jump to top / bottom of section" },
            { key = "<Tab>", desc = "Switch focus between Left (List) and Right (Preview) pane" },
        },
    },
    {
        title = "󰊢 STAGING & WORKING TREE",
        items = {
            { key = "s", desc = "Stage file (or selected visual lines in Diff Studio)" },
            { key = "u", desc = "Unstage file (or unstage hunk)" },
            { key = "a", desc = "Stage ALL changes across working tree" },
            { key = "U", desc = "Unstage ALL staged files" },
            { key = "X", desc = "Discard file changes / Drop stash / Bulk discard section" },
            { key = "z / Z", desc = "Stash working tree changes with optional message" },
            { key = "L", desc = "Open commit history log for file under cursor" },
        },
    },
    {
        title = "󰈚 DIFF STUDIO & INSPECTION",
        items = {
            { key = "d / <CR>", desc = "Open interactive Diff Studio for selected file" },
            { key = "]h / [h", desc = "Jump to next / previous hunk in Diff Studio" },
            { key = "<leader>ghb", desc = "Open floating Git Blame inspector card for line" },
            { key = "<leader>ghB", desc = "Toggle inline GitLens ghost blame text" },
        },
    },
    {
        title = "🌿 COMMITS, STASHES & BRANCHES",
        items = {
            { key = "c", desc = "Open Conventional Commit modal (<C-s> or <C-c><C-c> to save)" },
            { key = "A", desc = "Amend staged changes into last commit" },
            { key = "p / <CR> (stash)", desc = "Pop highlighted stash" },
            { key = "a (stash)", desc = "Apply highlighted stash without dropping" },
            { key = "c (commit)", desc = "Cherry-pick highlighted commit" },
            { key = "t (commit)", desc = "Revert highlighted commit" },
            { key = "R (commit)", desc = "Reset branch to commit (Soft, Mixed, Hard)" },
            { key = "y (commit)", desc = "Copy commit hash to clipboard" },
            { key = "b", desc = "Open Branch Manager view" },
            { key = "G", desc = "Open Visual Git Graph & Topology Studio" },
            { key = "<CR> (branch)", desc = "Checkout highlighted branch" },
            { key = "n (branch)", desc = "Create and checkout new branch" },
            { key = "m (branch)", desc = "Merge selected branch into HEAD" },
            { key = "r (branch)", desc = "Rename selected local branch" },
            { key = "d / D", desc = "Delete / Force delete highlighted branch" },
        },
    },
    {
        title = "🌐 REMOTES & SHARING",
        items = {
            { key = "P", desc = "Push commits to remote upstream" },
            { key = "F", desc = "Force push with lease (--force-with-lease)" },
            { key = "p", desc = "Pull commits from remote upstream (with rebase)" },
            { key = "f", desc = "Fetch all remotes and prune deleted branches" },
            { key = "<leader>gy", desc = "Copy GitHub / GitLab permalink for file + lines" },
            { key = "<leader>go", desc = "Open file + lines permalink in web browser" },
        },
    },
    {
        title = "󰙅 MERGE CONFLICT RESOLVER",
        items = {
            { key = "]x / [x", desc = "Jump to next / previous merge conflict marker" },
            { key = "<leader>gco / o", desc = "Choose Ours (Keep current change)" },
            { key = "<leader>gct / t", desc = "Choose Theirs (Keep incoming change)" },
            { key = "<leader>gcb / b", desc = "Choose Both (Keep current and incoming)" },
            { key = "<leader>gc0 / 0", desc = "Choose None (Discard conflict block)" },
        },
    },
    {
        title = "󰋖 GENERAL CONTROLS",
        items = {
            { key = "r", desc = "Refresh dashboard and reload Git state" },
            { key = "?", desc = "Toggle this Action Palette & Cheat Sheet" },
            { key = "q / <Esc>", desc = "Close current view / modal" },
        },
    },
}

--- Open the Quick Actions Help modal
function M.open()
    if M.win and vim.api.nvim_win_is_valid(M.win) then
        vim.api.nvim_win_close(M.win, true)
        return
    end

    local win, buf = ui.window.create({
        title = " 󰋖 Ktec-Git: Quick Actions & Keymaps ",
        width_ratio = 0.72,
        height_ratio = 0.82,
        on_close = function()
            M.win = nil
            M.buf = nil
        end,
    })

    M.win = win
    M.buf = buf

    local r = ui.renderer.new(buf)
    r:clear()

    r:add_line({
        { text = " 󰊢  KTEC-GIT CHEAT SHEET & ACTION PALETTE", hl = "KtecGitHeader" },
    })
    r:add_line({
        { text = " All actions and keymaps available across Ktec-Git views.", hl = "Comment" },
    })
    r:add_empty()

    for _, sec in ipairs(HELP_SECTIONS) do
        r:add_line({
            { text = " " .. sec.title, hl = "KtecGitSection" },
        })

        for _, item in ipairs(sec.items) do
            local spans = {
                { text = "   ", hl = "Normal" },
                { text = string.format("%-18s", "[" .. item.key .. "]"), hl = "KtecGitKey" },
                { text = " " .. item.desc, hl = "Normal" },
            }
            r:add_line(spans)
        end
        r:add_empty()
    end

    r:add_line({
        { text = " [q] or [<Esc>] Close", hl = "Comment" },
    })

    r:render()

    vim.keymap.set("n", "q", function()
        if M.win and vim.api.nvim_win_is_valid(M.win) then vim.api.nvim_win_close(M.win, true) end
    end, { buffer = buf, silent = true })
    vim.keymap.set("n", "<Esc>", function()
        if M.win and vim.api.nvim_win_is_valid(M.win) then vim.api.nvim_win_close(M.win, true) end
    end, { buffer = buf, silent = true })
    vim.keymap.set("n", "?", function()
        if M.win and vim.api.nvim_win_is_valid(M.win) then vim.api.nvim_win_close(M.win, true) end
    end, { buffer = buf, silent = true })
end

return M
