-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Dynamic theme highlight definitions
-- ─────────────────────────────────────────────────────────────────────────────

local M = {}

local function set_hl(name, def)
    def.default = true
    vim.api.nvim_set_hl(0, name, def)
end

--- Initialize or refresh all ktec-git highlight groups
function M.setup()
    set_hl("KtecGitNormal",       { link = "NormalFloat" })
    set_hl("KtecGitBorder",       { link = "FloatBorder" })
    set_hl("KtecGitTitle",        { link = "FloatTitle" })
    
    -- Status section headers
    set_hl("KtecGitHeader",       { bold = true, link = "Title" })
    set_hl("KtecGitBranch",       { bold = true, link = "Directory" })
    set_hl("KtecGitAhead",        { bold = true, link = "DiagnosticOk" })
    set_hl("KtecGitBehind",       { bold = true, link = "DiagnosticWarn" })
    
    -- File status colors
    set_hl("KtecGitStaged",       { link = "GitSignsAdd" })
    set_hl("KtecGitUnstaged",     { link = "GitSignsChange" })
    set_hl("KtecGitUntracked",    { link = "Comment" })
    set_hl("KtecGitConflict",     { bold = true, link = "DiagnosticError" })
    
    -- Commit history
    set_hl("KtecGitCommitHash",   { link = "Number" })
    set_hl("KtecGitCommitTime",   { link = "Comment" })
    set_hl("KtecGitCommitAuthor", { link = "Identifier" })
    set_hl("KtecGitCommitMsg",    { link = "Normal" })
    
    -- Action bar footer
    set_hl("KtecGitKey",          { bold = true, link = "Special" })
    set_hl("KtecGitAction",       { link = "Comment" })
    
    -- Diff views
    set_hl("KtecGitDiffAdd",      { link = "DiffAdd" })
    set_hl("KtecGitDiffDelete",   { link = "DiffDelete" })
    set_hl("KtecGitDiffHeader",   { bold = true, link = "Special" })
    set_hl("KtecGitDiffHunk",     { link = "Comment" })
    
    -- Line blame ghost text
    set_hl("KtecGitBlameGhost",   { italic = true, link = "Comment" })

    -- Git Graph Lanes & Badges
    set_hl("KtecGitGraphLane1",   { fg = "#7dcfff", bold = true })
    set_hl("KtecGitGraphLane2",   { fg = "#bb9af7", bold = true })
    set_hl("KtecGitGraphLane3",   { fg = "#73daca", bold = true })
    set_hl("KtecGitGraphLane4",   { fg = "#e0af68", bold = true })
    set_hl("KtecGitGraphLane5",   { fg = "#f7768e", bold = true })
    set_hl("KtecGitGraphTag",     { fg = "#e0af68", bold = true })
    set_hl("KtecGitGraphHead",    { fg = "#73daca", bold = true })
    set_hl("KtecGitGraphBranch",  { fg = "#7aa2f7", bold = true })
end

-- Refresh on ColorScheme change
local augroup = vim.api.nvim_create_augroup("KtecGitHighlights", { clear = true })
vim.api.nvim_create_autocmd("ColorScheme", {
    group = augroup,
    pattern = "*",
    callback = function()
        M.setup()
    end,
})

return M
