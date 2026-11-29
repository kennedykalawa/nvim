-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git configuration defaults
-- ─────────────────────────────────────────────────────────────────────────────

local M = {}

M.defaults = {
    -- Window UI preferences
    ui = {
        border = "rounded",
        width = 0.88,
        height = 0.82,
        winblend = 0,
        title_prefix = "  Ktec-Git ",
        position = "center",
    },

    -- Status & Diff icons
    icons = {
        staged    = "●",
        unstaged  = "○",
        untracked = "◌",
        conflict  = "✖",
        branch    = "",
        ahead     = "↑",
        behind    = "↓",
        stash     = "📦",
        commit    = "",
        tag       = "🏷",
    },

    -- GitLens-style inline blame
    blame = {
        enabled = true,
        delay = 300,
        virt_text_pos = "eol",
        format = "   󰊢 <author> • <time_ago> • <summary>",
    },

    -- Conventional commit types for quick selection
    conventional_commits = {
        { type = "feat",     desc = "A new feature" },
        { type = "fix",      desc = "A bug fix" },
        { type = "refactor", desc = "Code change that neither fixes a bug nor adds a feature" },
        { type = "chore",    desc = "Build process, dependencies, or tooling changes" },
        { type = "docs",     desc = "Documentation only changes" },
        { type = "style",    desc = "Formatting, missing semi colons, white-space, etc." },
        { type = "perf",     desc = "A code change that improves performance" },
        { type = "test",     desc = "Adding missing tests or correcting existing tests" },
    },

    -- Keymap overrides (empty uses defaults)
    keymaps = {},
}

M.options = vim.deepcopy(M.defaults)

function M.setup(user_opts)
    M.options = vim.tbl_deep_extend("force", M.defaults, user_opts or {})
    return M.options
end

return M
