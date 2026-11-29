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

--- Get git graph commits and branch topology
--- @param opts? table (max_count, all, query)
--- @param cb function (err, graph_entries)
function M.graph(opts, cb)
    if type(opts) == "function" then
        cb = opts
        opts = {}
    end
    opts = opts or {}

    local max_count = opts.max_count or 60
    local cmd = {
        "log",
        "--graph",
        opts.all ~= false and "--all" or nil,
        "-n", tostring(max_count),
        "--date=relative",
        "--pretty=format:__KTEC__|%h|%d|%s|%an|%cr|%H",
    }
    local clean_cmd = {}
    for _, c in ipairs(cmd) do
        if c then table.insert(clean_cmd, c) end
    end

    if opts.query and opts.query ~= "" then
        table.insert(clean_cmd, "--grep=" .. opts.query)
    end

    runner.run(clean_cmd, opts, function(err, stdout)
        if err then
            cb(err, nil)
            return
        end

        local entries = {}
        for _, line in ipairs(vim.split(stdout or "", "\n", { trimempty = true })) do
            local marker_idx = line:find("__KTEC__|", 1, true)
            if marker_idx then
                local graph_prefix = line:sub(1, marker_idx - 1)
                local commit_part = line:sub(marker_idx + 9)
                local parts = vim.split(commit_part, "|", { plain = true })
                if #parts >= 6 then
                    local refs = vim.trim(parts[2])
                    if refs:sub(1, 1) == "(" and refs:sub(-1) == ")" then
                        refs = refs:sub(2, -2)
                    end
                    table.insert(entries, {
                        is_commit = true,
                        graph = graph_prefix,
                        short_hash = parts[1],
                        refs = refs ~= "" and refs or nil,
                        subject = parts[3],
                        author = parts[4],
                        time_ago = parts[5],
                        hash = parts[6],
                    })
                end
            else
                table.insert(entries, {
                    is_commit = false,
                    graph = line,
                })
            end
        end

        cb(nil, entries)
    end)
end

return M
