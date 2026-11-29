-- ─────────────────────────────────────────────────────────────────────────────
-- Ktec: PDF Extraction & Reader Backend
-- ─────────────────────────────────────────────────────────────────────────────

local core = require("Ktec.plugins.reader.init")

local M = {}

--- Extract readable text from PDF file using pdftotext
--- @param filepath string
--- @param cb function (err, lines)
function M.extract(filepath, cb)
    if not filepath or filepath == "" or vim.fn.filereadable(filepath) ~= 1 then
        cb("PDF file not found or unreadable: " .. tostring(filepath), nil)
        return
    end

    if vim.fn.executable("pdftotext") ~= 1 then
        cb("pdftotext utility not found in PATH (install poppler-utils)", nil)
        return
    end

    vim.system({ "pdftotext", "-layout", filepath, "-" }, { text = true }, function(res)
        vim.schedule(function()
            if res.code ~= 0 then
                cb("pdftotext error: " .. tostring(res.stderr or "unknown error"), nil)
                return
            end

            local raw = res.stdout or ""
            local lines = vim.split(raw, "\n", { plain = true })

            -- Add a clean top banner
            local filename = vim.fn.fnamemodify(filepath, ":t")
            local header = {
                "# 📄 PDF Reader: " .. filename,
                "> Press `gx` or `<leader>vo` to open in external viewer • Press `q` to close",
                "---",
                "",
            }

            for i = #header, 1, -1 do
                table.insert(lines, 1, header[i])
            end

            cb(nil, lines)
        end)
    end)
end

--- Load and render PDF file in a buffer
--- @param buf number
--- @param filepath string
--- @param cb? function
function M.load_into_buffer(buf, filepath, cb)
    M.extract(filepath, function(err, lines)
        if err then
            vim.notify(err, vim.log.levels.ERROR, { title = "PDF Reader" })
            if cb then cb(err) end
            return
        end

        vim.bo[buf].modifiable = true
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
        vim.bo[buf].filetype = "markdown"

        core.setup_reader_buffer(buf, filepath)

        vim.notify("Loaded PDF: " .. vim.fn.fnamemodify(filepath, ":t"), vim.log.levels.INFO, { title = "PDF Reader" })
        if cb then cb(nil) end
    end)
end

return M
