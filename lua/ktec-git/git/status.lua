-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Working tree and staged status parser
-- ─────────────────────────────────────────────────────────────────────────────

local runner = require("ktec-git.git.runner")

local M = {}

--- Parse branch information from the porcelain header line `## <branch>...<upstream>`
--- @param line string
--- @return table
local function parse_branch_header(line)
    local header = line:gsub("^##%s*", "")
    local branch = {
        name = "HEAD",
        upstream = nil,
        ahead = 0,
        behind = 0,
        detached = false,
        initial = false,
    }

    if header:find("No commits yet on") then
        branch.name = header:match("No commits yet on%s+(%S+)") or "main"
        branch.initial = true
        return branch
    end

    if header:find("HEAD %(no branch%)") then
        branch.detached = true
        return branch
    end

    -- Extract ahead/behind counts if present
    local ahead = header:match("ahead (%d+)")
    local behind = header:match("behind (%d+)")
    if ahead then branch.ahead = tonumber(ahead) or 0 end
    if behind then branch.behind = tonumber(behind) or 0 end

    -- Strip bracketed counts
    local clean = header:gsub("%s*%[.-%]$", "")

    if clean:find("%.%.%.") then
        local parts = vim.split(clean, "%.%.%.")
        branch.name = parts[1]
        branch.upstream = parts[2]
    else
        branch.name = clean
    end

    return branch
end

--- Determine human-readable file status description
--- @param code string
--- @return string
local function status_desc(code)
    local map = {
        M = "modified",
        A = "added",
        D = "deleted",
        R = "renamed",
        C = "copied",
        U = "unmerged",
        ["?"] = "untracked",
    }
    return map[code] or code
end

--- Parse `git status --porcelain=v1 -b -uall` output
--- @param raw string
--- @return table status
function M.parse(raw)
    local lines = vim.split(raw or "", "\n", { trimempty = true })
    local result = {
        branch = { name = "unknown", ahead = 0, behind = 0 },
        staged = {},
        unstaged = {},
        untracked = {},
        conflicts = {},
        stats = {
            staged_count = 0,
            unstaged_count = 0,
            untracked_count = 0,
            conflict_count = 0,
            total_changes = 0,
        },
    }

    if #lines == 0 then
        return result
    end

    for _, line in ipairs(lines) do
        if line:sub(1, 2) == "##" then
            result.branch = parse_branch_header(line)
        else
            local x = line:sub(1, 1) -- index (staged)
            local y = line:sub(2, 2) -- worktree (unstaged)
            local rest = line:sub(4)

            -- Conflict detection (unmerged)
            local is_conflict = (x == "U" or y == "U") or
                               (x == "A" and y == "A") or
                               (x == "D" and y == "D")

            if is_conflict then
                table.insert(result.conflicts, {
                    path = rest,
                    status = x .. y,
                    desc = "conflict (" .. (x .. y) .. ")",
                })
            elseif x == "?" and y == "?" then
                table.insert(result.untracked, {
                    path = rest,
                    status = "?",
                    desc = "untracked",
                })
            else
                -- Check staged changes (x)
                if x ~= " " and x ~= "?" then
                    local path, orig_path = rest, nil
                    if x == "R" or x == "C" then
                        local parts = vim.split(rest, " %-> ")
                        if #parts == 2 then
                            orig_path = parts[1]
                            path = parts[2]
                        end
                    end
                    table.insert(result.staged, {
                        path = path,
                        orig_path = orig_path,
                        status = x,
                        desc = status_desc(x),
                    })
                end

                -- Check unstaged working tree changes (y)
                if y ~= " " and y ~= "?" then
                    local path = rest
                    if y == "R" or y == "C" then
                        local parts = vim.split(rest, " %-> ")
                        if #parts == 2 then
                            path = parts[2]
                        end
                    end
                    table.insert(result.unstaged, {
                        path = path,
                        status = y,
                        desc = status_desc(y),
                    })
                end
            end
        end
    end

    result.stats.staged_count = #result.staged
    result.stats.unstaged_count = #result.unstaged
    result.stats.untracked_count = #result.untracked
    result.stats.conflict_count = #result.conflicts
    result.stats.total_changes = result.stats.staged_count + result.stats.unstaged_count + result.stats.untracked_count + result.stats.conflict_count

    return result
end

--- Get status asynchronously
--- @param opts? table
--- @param cb function
function M.get(opts, cb)
    if type(opts) == "function" then
        cb = opts
        opts = {}
    end
    opts = opts or {}

    runner.run({ "status", "--porcelain=v1", "-b", "-uall" }, opts, function(err, stdout, stderr, code)
        if err then
            cb(err, nil)
            return
        end
        local parsed = M.parse(stdout)
        cb(nil, parsed)
    end)
end

--- Get status synchronously
--- @param opts? table
--- @return string? err, table? status
function M.get_sync(opts)
    local err, stdout = runner.run_sync({ "status", "--porcelain=v1", "-b", "-uall" }, opts)
    if err then
        return err, nil
    end
    return nil, M.parse(stdout)
end

return M
