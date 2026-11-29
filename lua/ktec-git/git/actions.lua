-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Git mutation actions (stage, unstage, commit, push, pull, discard)
-- ─────────────────────────────────────────────────────────────────────────────

local runner = require("ktec-git.git.runner")

local M = {}

--- Stage a file by relative path
--- @param path string
--- @param cb function
function M.stage_file(path, cb)
    runner.run({ "add", "--", path }, cb)
end

--- Unstage a file by relative path
--- @param path string
--- @param cb function
function M.unstage_file(path, cb)
    runner.run({ "restore", "--staged", "--", path }, cb)
end

--- Stage all changes in repository
--- @param cb function
function M.stage_all(cb)
    runner.run({ "add", "-A" }, cb)
end

--- Unstage all staged changes
--- @param cb function
function M.unstage_all(cb)
    runner.run({ "restore", "--staged", "." }, cb)
end

--- Discard unstaged changes to a file
--- @param path string
--- @param is_untracked? boolean
--- @param cb function
function M.discard_file(path, is_untracked, cb)
    if type(is_untracked) == "function" then
        cb = is_untracked
        is_untracked = false
    end

    if is_untracked then
        runner.run({ "clean", "-fd", "--", path }, cb)
    else
        runner.run({ "restore", "--", path }, cb)
    end
end

--- Commit staged changes with message
--- @param message string
--- @param opts? table (amend = boolean)
--- @param cb function
function M.commit(message, opts, cb)
    if type(opts) == "function" then
        cb = opts
        opts = {}
    end
    opts = opts or {}

    local cmd = { "commit", "-m", message }
    if opts.amend then
        table.insert(cmd, "--amend")
    end

    runner.run(cmd, cb)
end

--- Push to remote
--- @param remote? string
--- @param branch? string
--- @param opts? table (force = boolean, set_upstream = boolean)
--- @param cb function
function M.push(remote, branch, opts, cb)
    if type(remote) == "function" then
        cb = remote
        remote = nil
    elseif type(branch) == "function" then
        cb = branch
        branch = nil
    elseif type(opts) == "function" then
        cb = opts
        opts = {}
    end
    opts = opts or {}

    local cmd = { "push" }
    if opts.force then
        table.insert(cmd, "--force-with-lease")
    end
    if opts.set_upstream then
        table.insert(cmd, "-u")
    end
    if remote and remote ~= "" then
        table.insert(cmd, remote)
    end
    if branch and branch ~= "" then
        table.insert(cmd, branch)
    end

    runner.run(cmd, cb)
end

--- Pull changes from remote (uses --rebase by default)
--- @param remote? string
--- @param branch? string
--- @param cb function
function M.pull(remote, branch, cb)
    if type(remote) == "function" then
        cb = remote
        remote = nil
    elseif type(branch) == "function" then
        cb = branch
        branch = nil
    end

    local cmd = { "pull", "--rebase" }
    if remote and remote ~= "" then
        table.insert(cmd, remote)
    end
    if branch and branch ~= "" then
        table.insert(cmd, branch)
    end

    runner.run(cmd, cb)
end

--- Fetch updates from all remotes
--- @param cb function
function M.fetch(cb)
    runner.run({ "fetch", "--all", "--prune" }, cb)
end

--- Cherry pick a commit
--- @param hash string
--- @param cb function
function M.cherry_pick(hash, cb)
    runner.run({ "cherry-pick", hash }, cb)
end

--- Revert a commit
--- @param hash string
--- @param cb function
function M.revert(hash, cb)
    runner.run({ "revert", "--no-edit", hash }, cb)
end

--- Reset to a target commit
--- @param hash string
--- @param mode? string "soft"|"mixed"|"hard"
--- @param cb function
function M.reset(hash, mode, cb)
    if type(mode) == "function" then
        cb = mode
        mode = "mixed"
    end
    mode = mode or "mixed"
    runner.run({ "reset", "--" .. mode, hash }, cb)
end

--- Discard all changes in a given section or repository
--- @param target string "unstaged"|"untracked"|"all"
--- @param cb function
function M.discard_all(target, cb)
    if target == "untracked" then
        runner.run({ "clean", "-fd" }, cb)
    elseif target == "unstaged" then
        runner.run({ "restore", "." }, cb)
    else
        runner.run({ "restore", "." }, function(err)
            if err then cb(err) return end
            runner.run({ "clean", "-fd" }, cb)
        end)
    end
end

return M
