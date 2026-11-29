-- ─────────────────────────────────────────────────────────────────────────────
-- Ktec: Document Reader Core Engine (PDF, DOCX, MD)
-- ─────────────────────────────────────────────────────────────────────────────

local M = {}

--- Detect format of file based on extension
--- @param filepath string
--- @return string? format "pdf"|"docx"|"markdown"|"unknown"
function M.detect_format(filepath)
    if not filepath or filepath == "" then return nil end
    local ext = filepath:match("%.([^%.]+)$")
    if not ext then return nil end
    ext = ext:lower()

    if ext == "pdf" then
        return "pdf"
    elseif ext == "docx" or ext == "doc" then
        return "docx"
    elseif ext == "md" or ext == "markdown" then
        return "markdown"
    elseif ext == "epub" then
        return "epub"
    end
    return nil
end

--- Setup keymaps and options on reader buffer
--- @param buf number
--- @param filepath string
function M.setup_reader_buffer(buf, filepath)
    vim.bo[buf].modifiable = false
    vim.bo[buf].readonly = true
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "hide"
    vim.bo[buf].swapfile = false

    -- Window options
    pcall(function()
        vim.wo.wrap = true
        vim.wo.linebreak = true
        vim.wo.number = true
        vim.wo.relativenumber = false
        vim.wo.cursorline = true
    end)

    -- Buffer keymaps
    local map = function(lhs, rhs, desc)
        vim.keymap.set("n", lhs, rhs, { buffer = buf, silent = true, desc = desc })
    end

    map("q", function()
        pcall(vim.cmd, "bdelete")
    end, "Close document reader")

    map("gx", function()
        M.open_external(filepath)
    end, "Open in system viewer")

    map("<leader>vo", function()
        M.open_external(filepath)
    end, "Open in system viewer")
end

--- Open original document in system viewer
--- @param filepath string
function M.open_external(filepath)
    if not filepath or filepath == "" then return end
    vim.notify("Opening document in system viewer: " .. vim.fn.fnamemodify(filepath, ":t"), vim.log.levels.INFO, { title = "Document Reader" })
    if vim.ui and vim.ui.open then
        vim.ui.open(filepath)
    else
        vim.fn.jobstart({ "xdg-open", filepath }, { detach = true })
    end
end

--- Read and display document into buffer
--- @param buf number
--- @param filepath string
function M.read_document(buf, filepath)
    local fmt = M.detect_format(filepath)
    if fmt == "pdf" then
        require("Ktec.plugins.reader.pdf").load_into_buffer(buf, filepath)
    elseif fmt == "docx" then
        require("Ktec.plugins.reader.docx").load_into_buffer(buf, filepath)
    end
end

--- Setup automatic BufReadCmd hooks for document formats
function M.setup()
    local augroup = vim.api.nvim_create_augroup("KtecDocumentReader", { clear = true })

    vim.api.nvim_create_autocmd({ "BufReadCmd" }, {
        group = augroup,
        pattern = { "*.pdf", "*.docx", "*.doc" },
        callback = function(args)
            M.read_document(args.buf, args.file)
        end,
    })
end

return M
