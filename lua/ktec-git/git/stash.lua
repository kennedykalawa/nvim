-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Stash management backend
-- ─────────────────────────────────────────────────────────────────────────────

local runner = require("ktec-git.git.runner")

local M = {}

--- List all git stashes
--- @param opts? table
--- @param cb function
function M.list(opts, cb)
    if type(opts) == "function" then
        cb = opts
        opts = {}
    end
    opts = opts or {}

    local format = "%gd|%h|%cr|%gs"
    runner.run({ "stash", "list", "--pretty=format:" .. format }, opts, function(err, stdout)
        if err then
            cb(err, nil)
            return
        end

        local stashes = {}
        for _, line in ipairs(vim.split(stdout or "", "\n", { trimempty = true })) do
            local parts = vim.split(line, "|", { plain = true })
            if #parts >= 4 then
                local id = parts[1]
                local index = tonumber(id:match("{(%d+)}")) or 0
                table.insert(stashes, {
                    id = id,
                    index = index,
                    hash = parts[2],
                    time = parts[3],
                    message = parts[4],
                })
            end
        end

        cb(nil, stashes)
    end)
end

--- Push working changes to stash
--- @param message? string
--- @param include_untracked? boolean
--- @param cb function
function M.push(message, include_untracked, cb)
    if type(message) == "function" then
        cb = message
        message = nil
        include_untracked = false
    elseif type(include_untracked) == "function" then
        cb = include_untracked
        include_untracked = false
    end

    local cmd = { "stash", "push" }
    if include_untracked then
        table.insert(cmd, "-u")
    end
    if message and message ~= "" then
        table.insert(cmd, "-m")
        table.insert(cmd, message)
    end

    runner.run(cmd, cb)
end

--- Apply a stash without removing it
--- @param index? number|string
--- @param cb function
function M.apply(index, cb)
    if type(index) == "function" then
        cb = index
        index = 0
    end
    local target = type(index) == "number" and ("stash@{" .. index .. "}") or (index or "stash@{0}")
    runner.run({ "stash", "apply", target }, cb)
end

--- Pop a stash (apply and drop)
--- @param index? number|string
--- @param cb function
function M.pop(index, cb)
    if type(index) == "function" then
        cb = index
        index = 0
    end
    local target = type(index) == "number" and ("stash@{" .. index .. "}") or (index or "stash@{0}")
    runner.run({ "stash", "pop", target }, cb)
end

--- Drop a stash
--- @param index? number|string
--- @param cb function
function M.drop(index, cb)
    if type(index) == "function" then
        cb = index
        index = 0
    end
    local target = type(index) == "number" and ("stash@{" .. index .. "}") or (index or "stash@{0}")
    runner.run({ "stash", "drop", target }, cb)
end

return M
