-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Commit log & history parser
-- ─────────────────────────────────────────────────────────────────────────────

local runner = require("ktec-git.git.runner")

local M = {}

--- Get recent commit history with structured metadata
--- @param opts? table Process options (max_count, file, line_range, etc.)
--- @param cb function
function M.get(opts, cb)
    if type(opts) == "function" then
        cb = opts
        opts = {}
    end
    opts = opts or {}

    local max_count = opts.max_count or 30
    local format = "%H|%h|%an|%ae|%cr|%s"
    local cmd = { "log", "-n", tostring(max_count), "--pretty=format:" .. format }

    if opts.line_range and opts.file then
        -- Format: -L <start>,<end>:<file>
        table.insert(cmd, string.format("-L %d,%d:%s", opts.line_range[1], opts.line_range[2], opts.file))
    elseif opts.file then
        table.insert(cmd, "--")
        table.insert(cmd, opts.file)
    end

    runner.run(cmd, opts, function(err, stdout)
        if err then
            cb(err, nil)
            return
        end

        local commits = {}
        for _, line in ipairs(vim.split(stdout or "", "\n", { trimempty = true })) do
            local parts = vim.split(line, "|", { plain = true })
            if #parts >= 6 then
                table.insert(commits, {
                    hash = parts[1],
                    short_hash = parts[2],
                    author = parts[3],
                    email = parts[4],
                    time_ago = parts[5],
                    subject = parts[6],
                })
            end
        end

        cb(nil, commits)
    end)
end

--- Get detailed commit message and patch
--- @param hash string
--- @param cb function
function M.show(hash, cb)
    runner.run({ "show", "--stat", "--patch", hash }, cb)
end

return M
