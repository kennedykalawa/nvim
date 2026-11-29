-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Branch & remote management backend
-- ─────────────────────────────────────────────────────────────────────────────

local runner = require("ktec-git.git.runner")

local M = {}

--- Parse branch track string e.g. `[ahead 1, behind 2]`
--- @param track string
--- @return number ahead, number behind
local function parse_track(track)
    local ahead = track:match("ahead (%d+)")
    local behind = track:match("behind (%d+)")
    return tonumber(ahead) or 0, tonumber(behind) or 0
end

--- List all local and remote branches
--- @param opts? table
--- @param cb function
function M.list(opts, cb)
    if type(opts) == "function" then
        cb = opts
        opts = {}
    end
    opts = opts or {}

    local format = "%(HEAD)|%(refname)|%(upstream:short)|%(upstream:track)|%(objectname:short)|%(subject)"
    runner.run({ "branch", "-a", "--format=" .. format }, opts, function(err, stdout)
        if err then
            cb(err, nil)
            return
        end

        local local_branches = {}
        local remote_branches = {}
        local current_branch = nil

        for _, line in ipairs(vim.split(stdout or "", "\n", { trimempty = true })) do
            local parts = vim.split(line, "|", { plain = true })
            if #parts >= 6 then
                local is_head = (parts[1] == "*")
                local refname = parts[2]
                local upstream = (#parts[3] > 0) and parts[3] or nil
                local track = parts[4]
                local hash = parts[5]
                local subject = parts[6]

                local ahead, behind = parse_track(track)

                if refname:find("^refs/heads/") then
                    local name = refname:gsub("^refs/heads/", "")
                    if is_head then current_branch = name end
                    table.insert(local_branches, {
                        name = name,
                        ref = refname,
                        is_current = is_head,
                        upstream = upstream,
                        ahead = ahead,
                        behind = behind,
                        hash = hash,
                        subject = subject,
                    })
                elseif refname:find("^refs/remotes/") and not refname:find("/HEAD$") then
                    local name = refname:gsub("^refs/remotes/", "")
                    table.insert(remote_branches, {
                        name = name,
                        ref = refname,
                        hash = hash,
                        subject = subject,
                    })
                end
            end
        end

        cb(nil, {
            current = current_branch,
            locals = local_branches,
            remotes = remote_branches,
        })
    end)
end

--- Checkout an existing branch
--- @param name string
--- @param cb function
function M.checkout(name, cb)
    runner.run({ "checkout", name }, cb)
end

--- Create and checkout a new branch
--- @param new_name string
--- @param base? string
--- @param cb function
function M.create(new_name, base, cb)
    if type(base) == "function" then
        cb = base
        base = nil
    end
    local cmd = { "checkout", "-b", new_name }
    if base and base ~= "" then
        table.insert(cmd, base)
    end
    runner.run(cmd, cb)
end

--- Delete a local branch
--- @param name string
--- @param force? boolean
--- @param cb function
function M.delete(name, force, cb)
    if type(force) == "function" then
        cb = force
        force = false
    end
    local flag = force and "-D" or "-d"
    runner.run({ "branch", flag, name }, cb)
end

--- Merge a branch into the current HEAD
--- @param name string
--- @param cb function
function M.merge(name, cb)
    runner.run({ "merge", name }, cb)
end

--- Rename a local branch
--- @param old_name string
--- @param new_name string
--- @param cb function
function M.rename(old_name, new_name, cb)
    runner.run({ "branch", "-m", old_name, new_name }, cb)
end

return M
