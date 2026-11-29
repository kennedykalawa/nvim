-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Core async Git process runner
-- ─────────────────────────────────────────────────────────────────────────────

local M = {}

--- Resolve git repository root for given or current working directory
--- @param cwd? string
--- @return string? root
function M.get_root(cwd)
    local candidate = cwd
    if not candidate or candidate == "" then
        if vim.bo.buftype == "" then
            local buf_path = vim.api.nvim_buf_get_name(0)
            if buf_path and buf_path ~= "" and not buf_path:find("://") then
                candidate = vim.fs.dirname(buf_path)
            end
        end
    end

    if not candidate or candidate == "" or candidate:find("://") or vim.fn.isdirectory(candidate) ~= 1 then
        candidate = vim.uv.cwd()
    end

    local res = vim.system({ "git", "rev-parse", "--show-toplevel" }, { cwd = candidate, text = true }):wait()
    if res.code == 0 and res.stdout then
        return vim.trim(res.stdout)
    end
    return nil
end

--- Check whether current or given path is inside a git repository
--- @param cwd? string
--- @return boolean
function M.is_git_repo(cwd)
    return M.get_root(cwd) ~= nil
end

--- Prepare git command arguments list
--- @param args string[]|string
--- @return string[]
local function normalize_cmd(args)
    if type(args) == "string" then
        args = vim.split(args, "%s+", { trimempty = true })
    end
    if args[1] ~= "git" then
        table.insert(args, 1, "git")
    end
    return args
end

--- Run an asynchronous Git command
--- @param args string[]|string Git command and arguments
--- @param opts? table Process options (cwd, env, timeout, etc.)
--- @param cb function Callback invoked with `(err, stdout, stderr, code)`
function M.run(args, opts, cb)
    if type(opts) == "function" then
        cb = opts
        opts = {}
    end
    opts = opts or {}
    local cmd = normalize_cmd(args)
    local cwd = (opts.cwd and opts.cwd ~= "") and opts.cwd or M.get_root() or vim.uv.cwd()

    local system_opts = {
        cwd = cwd,
        text = true,
        env = opts.env,
        timeout = opts.timeout or 15000,
    }

    local on_exit = function(res)
        vim.schedule(function()
            if not cb then return end
            if res.code ~= 0 then
                local err_msg = (res.stderr and #res.stderr > 0) and res.stderr or ("git exited with code " .. res.code)
                cb(vim.trim(err_msg), res.stdout or "", res.stderr or "", res.code)
            else
                cb(nil, res.stdout or "", res.stderr or "", res.code)
            end
        end)
    end

    vim.system(cmd, system_opts, on_exit)
end

--- Run a synchronous Git command (use sparingly)
--- @param args string[]|string Git command and arguments
--- @param opts? table Process options
--- @return string? err, string stdout, string stderr, number code
function M.run_sync(args, opts)
    opts = opts or {}
    local cmd = normalize_cmd(args)
    local cwd = (opts.cwd and opts.cwd ~= "") and opts.cwd or M.get_root() or vim.uv.cwd()

    local res = vim.system(cmd, {
        cwd = cwd,
        text = true,
        timeout = opts.timeout or 10000,
    }):wait()

    if res.code ~= 0 then
        local err_msg = (res.stderr and #res.stderr > 0) and res.stderr or ("git exited with code " .. res.code)
        return vim.trim(err_msg), res.stdout or "", res.stderr or "", res.code
    end
    return nil, res.stdout or "", res.stderr or "", res.code
end

return M
