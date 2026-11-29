-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Git Blame Parser Backend
-- ─────────────────────────────────────────────────────────────────────────────

local runner = require("ktec-git.git.runner")

local M = {}

--- Calculate human-readable relative time
--- @param timestamp number
--- @return string
function M.format_relative_time(timestamp)
    if not timestamp or timestamp <= 0 then return "unknown" end
    local now = os.time()
    local diff = now - timestamp
    if diff < 0 then diff = 0 end

    if diff < 60 then
        return "just now"
    elseif diff < 3600 then
        local m = math.floor(diff / 60)
        return m .. (m == 1 and " minute ago" or " minutes ago")
    elseif diff < 86400 then
        local h = math.floor(diff / 3600)
        return h .. (h == 1 and " hour ago" or " hours ago")
    elseif diff < 86400 * 30 then
        local d = math.floor(diff / 86400)
        return d .. (d == 1 and " day ago" or " days ago")
    elseif diff < 86400 * 365 then
        local mo = math.floor(diff / (86400 * 30))
        return mo .. (mo == 1 and " month ago" or " months ago")
    else
        local y = math.floor(diff / (86400 * 365))
        return y .. (y == 1 and " year ago" or " years ago")
    end
end

--- Parse porcelain output of git blame
--- @param stdout string
--- @return table? blame_info
local function parse_porcelain(stdout)
    if not stdout or vim.trim(stdout) == "" then return nil end

    local lines = vim.split(stdout, "\n", { trimempty = true })
    if #lines == 0 then return nil end

    local first_line = lines[1]
    local hash = first_line:match("^(%x+)") or ""
    local is_uncommitted = hash:find("^0+$") ~= nil

    local info = {
        hash = hash,
        short_hash = hash:sub(1, 8),
        is_uncommitted = is_uncommitted,
        author = is_uncommitted and "You" or "Unknown",
        author_mail = "",
        author_time = 0,
        committer = "",
        committer_mail = "",
        committer_time = 0,
        summary = is_uncommitted and "Not committed yet" or "",
        filename = "",
    }

    for i = 2, #lines do
        local line = lines[i]
        if line:find("^author ") then
            info.author = line:gsub("^author ", "")
        elseif line:find("^author%-mail ") then
            info.author_mail = (line:gsub("^author%-mail ", "")):gsub("[<>]", "")
        elseif line:find("^author%-time ") then
            info.author_time = tonumber(line:match("(%d+)")) or 0
        elseif line:find("^committer ") then
            info.committer = line:gsub("^committer ", "")
        elseif line:find("^committer%-mail ") then
            info.committer_mail = (line:gsub("^committer%-mail ", "")):gsub("[<>]", "")
        elseif line:find("^committer%-time ") then
            info.committer_time = tonumber(line:match("(%d+)")) or 0
        elseif line:find("^summary ") then
            info.summary = line:gsub("^summary ", "")
        elseif line:find("^filename ") then
            info.filename = line:gsub("^filename ", "")
        end
    end

    info.relative_time = M.format_relative_time(info.author_time)
    info.date = info.author_time > 0 and os.date("%Y-%m-%d %H:%M", info.author_time) or "Uncommitted"

    return info
end

--- Get blame info for a specific line in a file
--- @param file string Relative or absolute file path
--- @param lnum number 1-indexed line number
--- @param cb function
function M.line(file, lnum, cb)
    lnum = lnum or 1
    local cmd = { "blame", "-L", string.format("%d,%d", lnum, lnum), "--porcelain", file }
    runner.run(cmd, function(err, stdout)
        if err then
            cb(err, nil)
            return
        end
        local info = parse_porcelain(stdout)
        cb(nil, info)
    end)
end

return M
