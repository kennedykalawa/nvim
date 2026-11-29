-- ─────────────────────────────────────────────────────────────────────────────
-- Ktec: DOCX Extraction & Markdown Converter Backend
-- ─────────────────────────────────────────────────────────────────────────────

local core = require("Ktec.plugins.reader.init")

local M = {}

local PYTHON_DOCX_SCRIPT = [[
import sys, zipfile, xml.etree.ElementTree as ET

docx_path = sys.argv[1]
try:
    with zipfile.ZipFile(docx_path) as z:
        xml_bytes = z.read('word/document.xml')
except Exception as e:
    sys.stderr.write(f"Failed to read docx archive: {e}\n")
    sys.exit(1)

tree = ET.fromstring(xml_bytes)
ns = {'w': 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'}

output = []
for p in tree.iterfind('.//w:p', ns):
    # Check for heading style
    style_elem = p.find('.//w:pPr/w:pStyle', ns)
    style = style_elem.attrib.get(f'{{{ns["w"]}}}val', '') if style_elem is not None else ''

    # Collect run text
    texts = []
    for t in p.iterfind('.//w:t', ns):
        if t.text:
            texts.append(t.text)
    line = "".join(texts).strip()

    if not line:
        output.append("")
        continue

    if 'Heading1' in style:
        output.append(f"# {line}")
    elif 'Heading2' in style:
        output.append(f"## {line}")
    elif 'Heading3' in style:
        output.append(f"### {line}")
    elif 'ListBullet' in style or p.find('.//w:numPr', ns) is not None:
        output.append(f"- {line}")
    else:
        output.append(line)

print("\n\n".join(output))
]]

--- Extract readable markdown from DOCX file
--- @param filepath string
--- @param cb function (err, lines)
function M.extract(filepath, cb)
    if not filepath or filepath == "" or vim.fn.filereadable(filepath) ~= 1 then
        cb("DOCX file not found or unreadable: " .. tostring(filepath), nil)
        return
    end

    if vim.fn.executable("python3") ~= 1 then
        cb("python3 not found in PATH", nil)
        return
    end

    vim.system({ "python3", "-c", PYTHON_DOCX_SCRIPT, filepath }, { text = true }, function(res)
        vim.schedule(function()
            if res.code ~= 0 then
                cb("DOCX extraction error: " .. tostring(res.stderr or "unknown error"), nil)
                return
            end

            local raw = res.stdout or ""
            local lines = vim.split(raw, "\n", { plain = true })

            local filename = vim.fn.fnamemodify(filepath, ":t")
            local header = {
                "# 📝 Word Document: " .. filename,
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

--- Load and render DOCX file in a buffer
--- @param buf number
--- @param filepath string
--- @param cb? function
function M.load_into_buffer(buf, filepath, cb)
    M.extract(filepath, function(err, lines)
        if err then
            vim.notify(err, vim.log.levels.ERROR, { title = "DOCX Reader" })
            if cb then cb(err) end
            return
        end

        vim.bo[buf].modifiable = true
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
        vim.bo[buf].filetype = "markdown"

        core.setup_reader_buffer(buf, filepath)

        vim.notify("Loaded Word Document: " .. vim.fn.fnamemodify(filepath, ":t"), vim.log.levels.INFO, { title = "DOCX Reader" })
        if cb then cb(nil) end
    end)
end

return M
