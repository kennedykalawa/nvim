-- ─────────────────────────────────────────────────────────────────────────────
-- Supercharged Git Suite (VS Code & GitLens Killer)
-- ─────────────────────────────────────────────────────────────────────────────

return {
    -- ─── 1. Gitsigns: Hunk actions, inline diffs, & GitLens-style blame ─────
    {
        "lewis6991/gitsigns.nvim",
        event = { "BufReadPre", "BufNewFile" },
        opts = {
            signs = {
                add          = { text = "▎" },
                change       = { text = "▎" },
                delete       = { text = "" },
                topdelete    = { text = "▔" },
                changedelete = { text = "▎" },
                untracked    = { text = "┆" },
            },
            signs_staged = {
                add          = { text = "▎" },
                change       = { text = "▎" },
                delete       = { text = "" },
                topdelete    = { text = "▔" },
                changedelete = { text = "▎" },
            },
            -- GitLens-style subtle inline blame on the active line
            current_line_blame = true,
            current_line_blame_opts = {
                virt_text = true,
                virt_text_pos = "eol",
                delay = 350,
                ignore_whitespace = false,
            },
            current_line_blame_formatter = "   󰊢 <author> • <author_time:%Y-%m-%d> • <summary>",
            preview_config = {
                border = "rounded",
                style = "minimal",
                relative = "cursor",
                row = 0,
                col = 1,
            },
            on_attach = function(bufnr)
                local gs = package.loaded.gitsigns
                local function map(mode, l, r, desc)
                    vim.keymap.set(mode, l, r, { buffer = bufnr, desc = desc })
                end

                -- Hunk Navigation (VS Code / GitLens style)
                map("n", "]h", function()
                    if vim.wo.diff then return "]h" end
                    vim.schedule(function() gs.next_hunk() end)
                    return "<Ignore>"
                end, "Next hunk")
                map("n", "[h", function()
                    if vim.wo.diff then return "[h" end
                    vim.schedule(function() gs.prev_hunk() end)
                    return "<Ignore>"
                end, "Prev hunk")

                -- Hunk Staging / Resetting (instant, no panel needed)
                map({ "n", "v" }, "<leader>ghs", ":Gitsigns stage_hunk<CR>", "Stage hunk/selection")
                map({ "n", "v" }, "<leader>ghr", ":Gitsigns reset_hunk<CR>", "Reset hunk/selection")
                map("n", "<leader>ghS", gs.stage_buffer, "Stage buffer")
                map("n", "<leader>ghR", gs.reset_buffer, "Reset buffer")
                map("n", "<leader>ghu", gs.undo_stage_hunk, "Undo stage hunk")

                -- Previews & VS Code-like Inline Diffs
                map("n", "<leader>ghp", gs.preview_hunk, "Preview hunk (popup)")
                map("n", "<leader>ghi", gs.preview_hunk_inline, "Preview hunk (inline)")
                map("n", "<leader>ghd", gs.toggle_deleted, "Toggle deleted lines (inline)")
                map("n", "<leader>ghw", gs.toggle_word_diff, "Toggle word diff")

                -- Blame
                map("n", "<leader>ghb", function() require("ktec-git").inspect_blame() end, "Ktec-Git Blame inspector")
                map("n", "<leader>ghB", function() require("ktec-git").toggle_blame() end, "Toggle GitLens inline blame")

                -- Diffing
                map("n", "<leader>ghD", gs.diffthis, "Diff buffer vs index")
                map("n", "<leader>ght", function() gs.diffthis("~") end, "Diff buffer vs last commit")

                -- Text Object: 'ih' (e.g. `dih` delete hunk, `yih` yank hunk)
                map({ "o", "x" }, "ih", ":<C-U>Gitsigns select_hunk<CR>", "Inner hunk")
            end,
        },
    },

    -- ─── 2. Diffview: Professional 2-way & 3-way Diff & History Studio ──────
    {
        "sindrets/diffview.nvim",
        cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewToggleFiles", "DiffviewFocusFiles", "DiffviewFileHistory" },
        keys = {
            {
                "<leader>gd",
                function()
                    local file = vim.fn.expand("%:~:.")
                    if file == "" or vim.bo.buftype ~= "" then file = nil end
                    require("ktec-git").open_diff(file)
                end,
                desc = "Ktec-Git Diff Studio",
            },
            {
                "<leader>gD",
                function()
                    if next(require("diffview.lib").views) == nil then
                        vim.cmd("DiffviewOpen")
                    else
                        vim.cmd("DiffviewClose")
                    end
                end,
                desc = "Diffview (side-by-side split)",
            },
            { "<leader>gfh", "<cmd>DiffviewFileHistory %<CR>", desc = "File history (diffview)" },
            { "<leader>gH",  "<cmd>DiffviewFileHistory<CR>",   desc = "Branch / Repo history" },
        },
        opts = {
            enhanced_diff_hl = true,
            view = {
                default      = { layout = "diff2_horizontal" },
                file_history = { layout = "diff2_horizontal" },
            },
        },
    },

    -- ─── 3. Neogit: Magit-style Git Command Center ──────────────────────────
    {
        "NeogitOrg/neogit",
        cmd = "Neogit",
        dependencies = { "nvim-lua/plenary.nvim", "sindrets/diffview.nvim" },
        keys = {
            { "<leader>gn", "<cmd>Neogit<CR>", desc = "Neogit (Magit status)" },
        },
        opts = {
            integrations = { diffview = true },
            graph_style  = "unicode",
        },
    },

    -- ─── 4. Git-Conflict: Visual 3-Way Merge Conflict Resolver ──────────────
    {
        "akinsho/git-conflict.nvim",
        event = "BufReadPre",
        version = "*",
        opts = {
            default_mappings = true,
            default_commands = true,
            disable_diagnostics = false,
            list_opener = "copen",
            highlights = {
                incoming = "DiffAdd",
                current  = "DiffText",
            },
        },
        keys = {
            { "<leader>gco", "<cmd>GitConflictChooseOurs<CR>",   desc = "Conflict: Choose Ours" },
            { "<leader>gct", "<cmd>GitConflictChooseTheirs<CR>", desc = "Conflict: Choose Theirs" },
            { "<leader>gcb", "<cmd>GitConflictChooseBoth<CR>",   desc = "Conflict: Choose Both" },
            { "<leader>gc0", "<cmd>GitConflictChooseNone<CR>",   desc = "Conflict: Choose None" },
            { "<leader>gcn", "<cmd>GitConflictNextConflict<CR>", desc = "Conflict: Next conflict" },
            { "<leader>gcp", "<cmd>GitConflictPrevConflict<CR>", desc = "Conflict: Prev conflict" },
            { "<leader>gcq", "<cmd>GitConflictListQf<CR>",       desc = "Conflict: List in quickfix" },
        },
    },

    -- ─── 5. Fugitive: Fast command-line Git integration ─────────────────────
    {
        "tpope/vim-fugitive",
        cmd = { "Git", "G", "Gdiffsplit", "Gvdiffsplit", "Gread", "Gwrite", "Ggrep" },
        keys = {
            { "<leader>gP",  function() vim.cmd("Git push") end,           desc = "Git push" },
            { "<leader>gpl", function() vim.cmd("Git pull --rebase") end,  desc = "Git pull (rebase)" },
            { "<leader>gt",  ":Git push -u origin ",                       desc = "Git push upstream..." },
        },
    },

    -- ─── 6. Snacks Git: LazyGit, Remote Links, & Fuzzy Git Pickers ──────────
    {
        "folke/snacks.nvim",
        optional = true,
        keys = {
            -- Ktec-Git Unified Native Dashboard (replaces LazyGit/Neogit)
            { "<leader>gg",  function() require("ktec-git").open() end,               desc = "Ktec-Git Dashboard" },
            { "<leader>gc",  function() require("ktec-git").commit() end,             desc = "Ktec-Git Commit Assistant" },
            { "<leader>gb",  function() require("ktec-git").branch() end,             desc = "Ktec-Git Branch Manager" },
            { "<leader>lg",  function() require("snacks").lazygit() end,               desc = "LazyGit (external TUI)" },
            { "<leader>gl",  function() require("snacks").lazygit.log() end,           desc = "LazyGit commits log" },
            { "<leader>gfl", function() require("snacks").lazygit.log_file() end,      desc = "LazyGit current file log" },

            -- GitLens remote links (open / copy GitHub / GitLab permalinks)
            {
                "<leader>go",
                function() require("ktec-git").open_in_browser() end,
                mode = { "n", "v" },
                desc = "Open on GitHub / GitLab (remote)",
            },
            {
                "<leader>gy",
                function() require("ktec-git").copy_permalink() end,
                mode = { "n", "v" },
                desc = "Copy GitHub / GitLab permalink",
            },
            {
                "<leader>g?",
                function() require("ktec-git").help() end,
                desc = "Ktec-Git Action Palette & Cheat Sheet",
            },

            -- Snacks Git Pickers (Fuzzy search with instant live diff preview)
            { "<leader>gB",  function() require("snacks").picker.git_branches({ layout = "select" }) end, desc = "Git branches (picker)" },
            { "<leader>gC",  function() require("snacks").picker.git_log() end,                            desc = "Git commit history (picker)" },
            { "<leader>gs",  function() require("snacks").picker.git_status() end,                         desc = "Git status (interactive stage)" },
            { "<leader>gL",  function() require("snacks").picker.git_log_line() end,                       desc = "Line history (GitLens)" },
            { "<leader>gf",  function() require("snacks").picker.git_log_file() end,                       desc = "File commit history" },
        },
    },

    -- ─── 7. Ktec-Git: Next-Gen Unified Git Suite & GitLens Engine ───────────
    {
        name = "ktec-git",
        dir = vim.fn.stdpath("config"),
        event = "VeryLazy",
        config = function()
            require("ktec-git").setup({
                blame = {
                    enabled = true,
                    delay = 300,
                },
            })
        end,
    },
}
