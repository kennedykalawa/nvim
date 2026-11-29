-- ─────────────────────────────────────────────────────────────────────────────
-- ktec-git: Buffer line & extmark rendering engine
-- ─────────────────────────────────────────────────────────────────────────────

local M = {}
local ns_id = vim.api.nvim_create_namespace("KtecGitRenderer")

local Renderer = {}
Renderer.__index = Renderer

--- Create a new renderer instance for a buffer
--- @param buf number
--- @return table
function M.new(buf)
    local self = setmetatable({
        buf = buf,
        lines = {},     -- string[]
        spans = {},     -- table[][] (list of { start_col, end_col, hl } per line)
        metadata = {},  -- table (line_idx -> arbitrary item data)
    }, Renderer)
    return self
end

--- Clear buffer contents and existing extmarks
function Renderer:clear()
    self.lines = {}
    self.spans = {}
    self.metadata = {}
    if vim.api.nvim_buf_is_valid(self.buf) then
        vim.api.nvim_buf_clear_namespace(self.buf, ns_id, 0, -1)
    end
end

--- Append an empty blank line
function Renderer:add_empty()
    table.insert(self.lines, "")
    table.insert(self.spans, {})
    table.insert(self.metadata, { type = "empty" })
end

--- Append a line formed from spans with attached metadata
--- @param spans table[] Array of `{ text = "...", hl = "..." }`
--- @param meta? table Associated data for this line (e.g. file path, section, commit)
function Renderer:add_line(spans, meta)
    local line_text = ""
    local line_spans = {}
    local col = 0

    for _, span in ipairs(spans) do
        local text = span.text or ""
        local hl = span.hl
        local len = #text

        if len > 0 then
            line_text = line_text .. text
            if hl and hl ~= "" then
                table.insert(line_spans, {
                    col_start = col,
                    col_end = col + len,
                    hl = hl,
                })
            end
            col = col + len
        end
    end

    table.insert(self.lines, line_text)
    table.insert(self.spans, line_spans)
    table.insert(self.metadata, meta or { type = "text" })
end

--- Commit rendered lines and extmarks to the buffer
function Renderer:render()
    if not vim.api.nvim_buf_is_valid(self.buf) then return end

    vim.bo[self.buf].modifiable = true
    vim.api.nvim_buf_clear_namespace(self.buf, ns_id, 0, -1)
    vim.api.nvim_buf_set_lines(self.buf, 0, -1, false, self.lines)

    for line_idx, line_spans in ipairs(self.spans) do
        for _, span in ipairs(line_spans) do
            vim.api.nvim_buf_set_extmark(self.buf, ns_id, line_idx - 1, span.col_start, {
                end_col = span.col_end,
                hl_group = span.hl,
            })
        end
    end

    vim.bo[self.buf].modifiable = false
end

--- Get metadata attached to a specific line
--- @param line_idx number 1-indexed line number
--- @return table?
function Renderer:get_line_data(line_idx)
    return self.metadata[line_idx]
end

return M
