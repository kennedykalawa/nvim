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

    map("r", function()
        M.read_document(buf, filepath)
    end, "Reload document")

    map("gx", function()
        M.open_external(filepath)
    end, "Open in system viewer")

    map("<CR>", function()
        M.open_external(filepath)
    end, "Open in system viewer")

    map("<leader>vo", function()
        M.open_external(filepath)
    end, "Open in system viewer")

    -- Navigation shortcuts
    map("]]", function()
        vim.fn.search([[^#\+\s\+\|^===\s\+Page\|^- - -]], "W")
    end, "Next section or page")

    map("[[", function()
        vim.fn.search([[^#\+\s\+\|^===\s\+Page\|^- - -]], "bW")
    end, "Previous section or page")
end

--- Open original document in system viewer
--- @param filepath? string
function M.open_external(filepath)
    filepath = filepath or vim.api.nvim_buf_get_name(0)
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

--- Open a document file in a reader buffer
--- @param filepath? string
function M.open(filepath)
    if not filepath or filepath == "" then
        local current = vim.api.nvim_buf_get_name(0)
        local fmt = M.detect_format(current)
        if fmt and fmt ~= "markdown" then
            filepath = current
        else
            vim.ui.input({ prompt = "Document path (PDF/DOCX): ", completion = "file" }, function(input)
                if input and input ~= "" then
                    M.open(vim.fn.expand(input))
                end
            end)
            return
        end
    end

    if vim.fn.filereadable(filepath) ~= 1 then
        vim.notify("File not found or unreadable: " .. filepath, vim.log.levels.ERROR, { title = "Document Reader" })
        return
    end

    local buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_set_current_buf(buf)
    local shortname = vim.fn.fnamemodify(filepath, ":t")
    vim.api.nvim_buf_set_name(buf, "reader://" .. shortname)
    M.read_document(buf, filepath)
end

--- Setup automatic BufReadCmd hooks and global commands
function M.setup()
    local augroup = vim.api.nvim_create_augroup("KtecDocumentReader", { clear = true })

    vim.api.nvim_create_autocmd({ "BufReadCmd" }, {
        group = augroup,
        pattern = { "*.pdf", "*.docx", "*.doc" },
        callback = function(args)
            M.read_document(args.buf, args.file)
        end,
    })

    -- Register User Commands
    vim.api.nvim_create_user_command("DocReader", function(opts)
        local path = opts.args ~= "" and vim.fn.expand(opts.args) or nil
        M.open(path)
    end, { nargs = "?", complete = "file", desc = "Open PDF or DOCX document in reader" })

    vim.api.nvim_create_user_command("DocOpenExternal", function(opts)
        local path = opts.args ~= "" and vim.fn.expand(opts.args) or nil
        M.open_external(path)
    end, { nargs = "?", complete = "file", desc = "Open document in OS default viewer" })

    -- Global Keymaps
    vim.keymap.set("n", "<leader>vr", function()
        M.open()
    end, { desc = "Document reader: open file" })

    vim.keymap.set("n", "<leader>vo", function()
        M.open_external()
    end, { desc = "Document reader: open external" })
end

return M
