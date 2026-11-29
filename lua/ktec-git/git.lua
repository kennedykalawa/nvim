-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Unified Git backend facade
-- ─────────────────────────────────────────────────────────────────────────────

local runner  = require("ktec-git.git.runner")
local status  = require("ktec-git.git.status")
local branch  = require("ktec-git.git.branch")
local stash   = require("ktec-git.git.stash")
local log     = require("ktec-git.git.log")
local diff    = require("ktec-git.git.diff")
local actions = require("ktec-git.git.actions")
local blame   = require("ktec-git.git.blame")
local remote  = require("ktec-git.git.remote")

local M = {
    runner  = runner,
    status  = status,
    branch  = branch,
    stash   = stash,
    log     = log,
    diff    = diff,
    actions = actions,
    blame   = blame,
    remote  = remote,
}

return M
