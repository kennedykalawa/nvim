-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Diff parser and hunk model
-- ─────────────────────────────────────────────────────────────────────────────

local runner = require("ktec-git.git.runner")

local M = {}

--- Parse unified diff text into structured files and hunks
--- @param raw string
--- @return table files
function M.parse(raw)
    local lines = vim.split(raw or "", "\n")
    local files = {}
    local current_file = nil
    local current_hunk = nil

    for _, line in ipairs(lines) do
        if line:find("^diff %-%-git") then
            current_file = {
                header = line,
                hunks = {},
            }
            table.insert(files, current_file)
            current_hunk = nil
        elseif line:find("^@@") then
            -- Format: @@ -old_start,old_lines +new_start,new_lines @@ optional heading
            local old_start, old_lines, new_start, new_lines = line:match("^@@ %-(%d+),?(%d*) %+(%d+),?(%d*) @@")
            if old_start and new_start and current_file then
                current_hunk = {
                    header = line,
                    old_start = tonumber(old_start),
                    old_lines = tonumber(old_lines) or 1,
                    new_start = tonumber(new_start),
                    new_lines = tonumber(new_lines) or 1,
                    lines = {},
                }
                table.insert(current_file.hunks, current_hunk)
            end
        elseif current_hunk then
            local prefix = line:sub(1, 1)
            if prefix == "+" or prefix == "-" or prefix == " " then
                table.insert(current_hunk.lines, {
                    type = prefix,
                    text = line:sub(2),
                    raw = line,
                })
            end
        end
    end

    return files
end

--- Get diff text for a file or entire working tree
--- @param opts? table (cached = boolean, file = string)
--- @param cb function
function M.get(opts, cb)
    if type(opts) == "function" then
        cb = opts
        opts = {}
    end
    opts = opts or {}

    local cmd = { "diff" }
    if opts.cached then
        table.insert(cmd, "--cached")
    end
    if opts.file then
        table.insert(cmd, "--")
        table.insert(cmd, opts.file)
    end

    runner.run(cmd, opts, function(err, stdout)
        if err then
            cb(err, nil)
            return
        end
        cb(nil, stdout, M.parse(stdout))
    end)
end

return M
