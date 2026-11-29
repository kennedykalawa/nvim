-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Remote URL & Permalink Parser Backend
-- ─────────────────────────────────────────────────────────────────────────────

local runner = require("ktec-git.git.runner")

local M = {}

--- Normalize git remote URL to https web format
--- @param url string
--- @return string? https_base_url, string? service_type ("github"|"gitlab"|"bitbucket"|"generic")
function M.normalize_url(url)
    if not url or url == "" then return nil, nil end
    local clean = vim.trim(url):gsub("%.git$", "")

    -- SSH format: git@github.com:owner/repo
    local host, path = clean:match("^git@([^:]+):(.+)$")
    if host and path then
        clean = "https://" .. host .. "/" .. path
    end

    -- SSH URL format: ssh://git@host:port/path
    local proto_host, proto_path = clean:match("^ssh://[^@]+@([^/:]+):?%d*/(.+)$")
    if proto_host and proto_path then
        clean = "https://" .. proto_host .. "/" .. proto_path
    end

    local service = "generic"
    if clean:find("github%.com") then
        service = "github"
    elseif clean:find("gitlab%.com") then
        service = "gitlab"
    elseif clean:find("bitbucket%.org") then
        service = "bitbucket"
    end

    return clean, service
end

--- Get remote URL for a given remote name (default "origin")
--- @param remote_name? string
--- @param cb function
function M.get_remote_url(remote_name, cb)
    if type(remote_name) == "function" then
        cb = remote_name
        remote_name = "origin"
    end
    remote_name = remote_name or "origin"

    runner.run({ "remote", "get-url", remote_name }, function(err, stdout)
        if err or not stdout or vim.trim(stdout) == "" then
            -- fallback to listing first remote
            runner.run({ "remote" }, function(r_err, r_stdout)
                local first_remote = vim.split(r_stdout or "", "\n", { trimempty = true })[1]
                if first_remote then
                    runner.run({ "remote", "get-url", first_remote }, function(_, out)
                        cb(nil, vim.trim(out or ""))
                    end)
                else
                    cb("No git remotes configured", nil)
                end
            end)
            return
        end
        cb(nil, vim.trim(stdout))
    end)
end

--- Construct web permalink for a file and line range
--- @param opts table { file: string, lstart?: number, lend?: number, use_branch?: boolean }
--- @param cb function (err, url)
function M.permalink(opts, cb)
    opts = opts or {}
    M.get_remote_url("origin", function(err, raw_url)
        if err or not raw_url then
            cb(err or "No remote URL found", nil)
            return
        end

        local base_url, service = M.normalize_url(raw_url)
        if not base_url then
            cb("Failed to parse remote URL: " .. tostring(raw_url), nil)
            return
        end

        -- Determine ref (commit hash for permalink, branch name if requested)
        local ref_cmd = opts.use_branch and { "rev-parse", "--abbrev-ref", "HEAD" } or { "rev-parse", "HEAD" }
        runner.run(ref_cmd, function(ref_err, ref_stdout)
            local ref = vim.trim(ref_stdout or "main")

            -- Relative file path in repository
            local file_cmd = opts.file and { "ls-files", "--full-name", opts.file } or nil
            if file_cmd then
                runner.run(file_cmd, function(_, file_stdout)
                    local rel_file = vim.trim(file_stdout or "")
                    if rel_file == "" then rel_file = opts.file end

                    local url
                    local lstart = opts.lstart
                    local lend = opts.lend

                    if service == "bitbucket" then
                        url = string.format("%s/src/%s/%s", base_url, ref, rel_file)
                        if lstart and lend and lstart ~= lend then
                            url = url .. string.format("#lines-%d:%d", lstart, lend)
                        elseif lstart then
                            url = url .. string.format("#lines-%d", lstart)
                        end
                    elseif service == "gitlab" then
                        url = string.format("%s/-/blob/%s/%s", base_url, ref, rel_file)
                        if lstart and lend and lstart ~= lend then
                            url = url .. string.format("#L%d-%d", lstart, lend)
                        elseif lstart then
                            url = url .. string.format("#L%d", lstart)
                        end
                    else -- github & generic
                        url = string.format("%s/blob/%s/%s", base_url, ref, rel_file)
                        if lstart and lend and lstart ~= lend then
                            url = url .. string.format("#L%d-L%d", lstart, lend)
                        elseif lstart then
                            url = url .. string.format("#L%d", lstart)
                        end
                    end

                    cb(nil, url)
                end)
            else
                -- Repo / branch / commit root url
                local url = string.format("%s/tree/%s", base_url, ref)
                cb(nil, url)
            end
        end)
    end)
end

return M
