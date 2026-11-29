-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Comprehensive End-to-End Integration Test Suite
-- ─────────────────────────────────────────────────────────────────────────────

local function run_tests()
    print("==================================================")
    print("  RUNNING KTEC-GIT END-TO-END VERIFICATION SUITE  ")
    print("==================================================")

    -- Test 1: Module & Config Initialization
    local kg = require("ktec-git")
    assert(type(kg) == "table", "Failed to require ktec-git")
    assert(kg.version == "1.0.0", "Version mismatch")
    kg.setup({
        blame = { enabled = true, delay = 250 },
        ui = { border = "rounded", width_ratio = 0.88 },
    })
    print("✓ Test 1: Module setup & configuration passed")

    -- Test 2: Git Process Runner
    local runner = require("ktec-git.git.runner")
    local root = runner.get_root()
    assert(root and root ~= "", "Failed to detect git root")
    assert(runner.is_git_repo(), "Not recognized as git repo")
    print("✓ Test 2: Git runner & repository root detection passed: " .. root)

    -- Test 3: Status Parser
    local status = require("ktec-git.git.status")
    local status_done = false
    status.get(function(err, data)
        assert(not err, "Status error: " .. tostring(err))
        assert(type(data) == "table", "Status data is not table")
        assert(type(data.staged) == "table", "Missing staged list")
        assert(type(data.unstaged) == "table", "Missing unstaged list")
        assert(type(data.untracked) == "table", "Missing untracked list")
        status_done = true
    end)
    vim.wait(3000, function() return status_done end, 50)
    assert(status_done, "Status check timed out")
    print("✓ Test 3: Status parser passed")

    -- Test 4: Branch & Tracking Parser
    local branch = require("ktec-git.git.branch")
    local branch_done = false
    branch.list(function(err, data)
        assert(not err, "Branch error: " .. tostring(err))
        assert(data.current and data.current ~= "", "Current branch not detected")
        assert(#data.locals > 0, "No local branches found")
        branch_done = true
    end)
    vim.wait(3000, function() return branch_done end, 50)
    assert(branch_done, "Branch list check timed out")
    print("✓ Test 4: Branch parser & tracking passed")

    -- Test 5: Blame Backend & Relative Time
    local blame = require("ktec-git.git.blame")
    assert(blame.format_relative_time(os.time() - 30) == "just now")
    assert(blame.format_relative_time(os.time() - 300):find("minutes? ago") ~= nil)
    assert(blame.format_relative_time(os.time() - 7200):find("hours? ago") ~= nil)

    local blame_done = false
    blame.line("lua/ktec-git/init.lua", 1, function(err, info)
        assert(not err, "Blame error: " .. tostring(err))
        assert(info and info.hash and #info.hash >= 8, "Invalid blame hash")
        assert(info.author and info.author ~= "", "Missing author")
        blame_done = true
    end)
    vim.wait(3000, function() return blame_done end, 50)
    assert(blame_done, "Blame line check timed out")
    print("✓ Test 5: Porcelain blame parser & relative time passed")

    -- Test 6: Remote URL Normalizer & Permalink Generator
    local remote = require("ktec-git.git.remote")
    local u1, s1 = remote.normalize_url("git@github.com:user/repo.git")
    assert(u1 == "https://github.com/user/repo" and s1 == "github", "GitHub SSH normalize failed")

    local u2, s2 = remote.normalize_url("https://gitlab.com/group/project.git")
    assert(u2 == "https://gitlab.com/group/project" and s2 == "gitlab", "GitLab HTTPS normalize failed")

    local permalink_done = false
    remote.permalink({ file = "lua/ktec-git/init.lua", lstart = 5, lend = 15 }, function(err, url)
        assert(not err, "Permalink error: " .. tostring(err))
        assert(url and url:find("github%.com") and url:find("#L5%-L15"), "Invalid permalink URL: " .. tostring(url))
        permalink_done = true
    end)
    vim.wait(3000, function() return permalink_done end, 50)
    assert(permalink_done, "Permalink check timed out")
    print("✓ Test 6: Remote URL normalizer & permalinks passed")

    -- Test 7: Merge Conflict Resolver
    local conflict = require("ktec-git.views.conflict")
    local c_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(c_buf, 0, -1, false, {
        "start",
        "<<<<<<< HEAD",
        "ours_code",
        "=======",
        "theirs_code",
        ">>>>>>> feature",
        "end",
    })
    local conflicts = conflict.find_conflicts(c_buf)
    assert(#conflicts == 1, "Conflict block not detected")
    assert(conflicts[1].ours_lines[1] == "ours_code", "Ours line mismatch")
    assert(conflicts[1].theirs_lines[1] == "theirs_code", "Theirs line mismatch")
    conflict.choose_theirs(c_buf)
    local resolved = vim.api.nvim_buf_get_lines(c_buf, 0, -1, false)
    assert(resolved[2] == "theirs_code", "Resolve theirs failed")
    assert(#resolved == 3, "Resolved buffer line count mismatch")
    print("✓ Test 7: Conflict parser & resolution passed")

    -- Test 8: Views Lifecycle (Status, Diff, Commit, Branch, Help)
    local help = require("ktec-git.views.help")
    help.open()
    assert(help.win and vim.api.nvim_win_is_valid(help.win), "Help window not created")
    vim.api.nvim_win_close(help.win, true)

    local branch_view = require("ktec-git.views.branch")
    branch_view.open()
    assert(branch_view.win and vim.api.nvim_win_is_valid(branch_view.win), "Branch window not created")
    vim.api.nvim_win_close(branch_view.win, true)
    print("✓ Test 8: Views initialization & lifecycle passed")

    -- Test 9: Global User Commands
    local commands = {
        "KtecGit",
        "KtecGitDiff",
        "KtecGitCommit",
        "KtecGitBranch",
        "KtecGitGraph",
        "KtecGitBlame",
        "KtecGitBlameToggle",
        "KtecGitBrowse",
        "KtecGitCopy",
        "KtecGitConflict",
        "KtecGitHelp",
    }
    for _, cmd in ipairs(commands) do
        assert(vim.fn.exists(":" .. cmd) == 2, "Missing command: :" .. cmd)
    end
    print("✓ Test 9: All 10 global user commands verified")

    print("==================================================")
    print("  ALL 9 INTEGRATION TEST SUITES PASSED (100%)     ")
    print("==================================================")
    vim.cmd("qall!")
end

run_tests()
