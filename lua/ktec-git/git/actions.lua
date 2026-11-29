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

return M
