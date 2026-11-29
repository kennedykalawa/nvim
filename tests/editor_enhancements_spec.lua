-- ─────────────────────────────────────────────────────────────────────────────
-- Ktec: Editor Enhancements & Document Reader Automated Verification Suite
-- ─────────────────────────────────────────────────────────────────────────────

local passed = 0
local failed = 0

local function test(name, fn)
    local ok, err = pcall(fn)
    if ok then
        passed = passed + 1
        print(string.format("  ✔ PASS: %s", name))
    else
        failed = failed + 1
        print(string.format("  ✖ FAIL: %s -> %s", name, tostring(err)))
    end
end

local function assert_eq(actual, expected, msg)
    if actual ~= expected then
        error(string.format("%s (expected: %s, got: %s)", msg or "Assertion failed", tostring(expected), tostring(actual)))
    end
end

print("════════════════════════════════════════════════════════════════")
print("  KTEC EDITOR ENHANCEMENTS & DOCUMENT READER TEST SUITE")
print("════════════════════════════════════════════════════════════════")

-- 1. Core Options Verification
test("options: responsive terminal cursor shaping configured", function()
    local cursor = vim.o.guicursor
    assert(cursor:find("block"), "Normal mode block cursor missing")
    assert(cursor:find("ver25"), "Insert mode vertical bar cursor missing")
    assert(cursor:find("hor20"), "Replace mode horizontal bar cursor missing")
end)

test("options: legacy netrw disabled in favor of oil and snacks", function()
    assert_eq(vim.g.loaded_netrw, 1, "loaded_netrw must be 1")
    assert_eq(vim.g.loaded_netrwPlugin, 1, "loaded_netrwPlugin must be 1")
end)

test("options: search highlighting with incsearch enabled", function()
    assert_eq(vim.o.incsearch, true, "incsearch should be enabled")
    assert_eq(vim.o.hlsearch, true, "hlsearch should be enabled")
end)

-- 2. Document Reader Core Tests
local reader = require("Ktec.reader")

test("reader: format detection handles PDF, DOCX, Images, Videos, MD", function()
    assert_eq(reader.detect_format("docs/manual.pdf"), "pdf", "Should detect pdf")
    assert_eq(reader.detect_format("contract.docx"), "docx", "Should detect docx")
    assert_eq(reader.detect_format("notes.doc"), "docx", "Should detect doc")
    assert_eq(reader.detect_format("photo.png"), "image", "Should detect png image")
    assert_eq(reader.detect_format("banner.jpg"), "image", "Should detect jpg image")
    assert_eq(reader.detect_format("anim.webp"), "image", "Should detect webp image")
    assert_eq(reader.detect_format("video.mp4"), "video", "Should detect mp4 video")
    assert_eq(reader.detect_format("movie.mkv"), "video", "Should detect mkv video")
    assert_eq(reader.detect_format("clip.webm"), "video", "Should detect webm video")
    assert_eq(reader.detect_format("README.md"), "markdown", "Should detect markdown")
    assert_eq(reader.detect_format("script.lua"), nil, "Should return nil for lua")
end)

test("reader: setup registers user commands and global keymaps", function()
    reader.setup()
    local cmds = vim.api.nvim_get_commands({})
    assert(cmds.DocReader ~= nil, "DocReader user command must be registered")
    assert(cmds.ImageViewer ~= nil, "ImageViewer user command must be registered")
    assert(cmds.VideoViewer ~= nil, "VideoViewer user command must be registered")
    assert(cmds.DocOpenExternal ~= nil, "DocOpenExternal user command must be registered")
end)

test("reader: buffer setup applies readonly nofile and navigation keymaps", function()
    local buf = vim.api.nvim_create_buf(false, true)
    reader.setup_reader_buffer(buf, "sample.pdf")

    assert_eq(vim.bo[buf].modifiable, false, "Buffer should not be modifiable")
    assert_eq(vim.bo[buf].readonly, true, "Buffer should be readonly")
    assert_eq(vim.bo[buf].buftype, "nofile", "Buffer should be nofile")

    local keymaps = vim.api.nvim_buf_get_keymap(buf, "n")
    local found_q = false
    local found_next = false
    for _, km in ipairs(keymaps) do
        if km.lhs == "q" then found_q = true end
        if km.lhs == "]]" then found_next = true end
    end
    assert(found_q, "q keymap missing in reader buffer")
    assert(found_next, "]] keymap missing in reader buffer")
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
end)

-- 3. Synthetic DOCX Parser Test
test("reader.docx: python3 xml extractor correctly renders headings and bullets", function()
    local docx_module = require("Ktec.reader.docx")
    assert(type(docx_module.extract) == "function", "docx extract function must exist")

    -- Create a synthetic .docx archive in /tmp using temporary python script
    local tmp_docx = "/tmp/ktec_test_doc.docx"
    local tmp_script = "/tmp/gen_docx.py"
    local f = io.open(tmp_script, "w")
    assert(f, "Cannot open tmp script")
    f:write([[
import zipfile
content = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    <w:p><w:pPr><w:pStyle w:val="Heading1"/></w:pPr><w:r><w:t>Sample Heading 1</w:t></w:r></w:p>
    <w:p><w:pPr><w:pStyle w:val="ListBullet"/></w:pPr><w:r><w:t>First item</w:t></w:r></w:p>
    <w:p><w:r><w:t>Normal paragraph text.</w:t></w:r></w:p>
  </w:body>
</w:document>"""
with zipfile.ZipFile('/tmp/ktec_test_doc.docx', 'w') as z:
    z.writestr('word/document.xml', content)
]])
    f:close()

    os.execute("python3 /tmp/gen_docx.py")
    os.remove(tmp_script)
    assert(vim.fn.filereadable(tmp_docx) == 1, "Failed to create temp docx")

    local done = false
    local result_lines = nil
    docx_module.extract(tmp_docx, function(err, lines)
        assert(err == nil, "Error during docx extract: " .. tostring(err))
        result_lines = lines
        done = true
    end)

    vim.wait(3000, function() return done end, 50)
    assert(done, "Docx extract timed out")
    assert(result_lines ~= nil, "Result lines should not be nil")

    local joined = table.concat(result_lines, "\n")
    assert(joined:find("# Sample Heading 1"), "Heading 1 should be converted to # markdown")
    assert(joined:find("%- First item"), "Bullet should be converted to - markdown")
    assert(joined:find("Normal paragraph text"), "Paragraph text should be preserved")

    os.remove(tmp_docx)
end)

-- 4. PDF Reader Backend Test
test("reader.pdf: pdftotext extractor presence and graceful error handling", function()
    local pdf_module = require("Ktec.reader.pdf")
    assert(type(pdf_module.extract) == "function", "pdf extract function must exist")

    local done = false
    local caught_err = nil
    pdf_module.extract("/tmp/non_existent_file.pdf", function(err, lines)
        caught_err = err
        done = true
    end)
    assert(done, "Synchronous error check expected for missing file")
    assert(caught_err ~= nil, "Should report error for non-existent file")
end)

-- 5. Image & Video Viewer Backend Tests
test("reader.image: metadata extractor presence and error handling", function()
    local img_module = require("Ktec.reader.image")
    assert(type(img_module.get_metadata) == "function", "image get_metadata function must exist")

    local done = false
    local caught_err = nil
    img_module.get_metadata("/tmp/non_existent_image.png", function(err, meta)
        caught_err = err
        done = true
    end)
    assert(done, "Should complete check for missing image")
    assert(caught_err ~= nil, "Should report error for non-existent image")
end)

test("reader.video: ffprobe metadata extractor presence and error handling", function()
    local video_module = require("Ktec.reader.video")
    assert(type(video_module.get_metadata) == "function", "video get_metadata function must exist")

    local done = false
    local caught_err = nil
    video_module.get_metadata("/tmp/non_existent_video.mp4", function(err, meta)
        caught_err = err
        done = true
    end)
    assert(done, "Should complete check for missing video")
    assert(caught_err ~= nil, "Should report error for non-existent video")
end)

-- 6. DAP Breakpoint Keymap Collision Verification
test("dap: breakpoint keymap is mapped to <leader>db to protect <leader>b bufferline", function()
    -- Ensure <leader>b is not solely intercepted by a single DAP map
    local normal_maps = vim.api.nvim_get_keymap("n")
    local leader_b_exact = false
    for _, map in ipairs(normal_maps) do
        if map.lhs == " b" or map.lhs == "<Leader>b" or map.lhs == "<leader>b" then
            leader_b_exact = true
        end
    end
    assert(not leader_b_exact, "<leader>b exact map must not exist so bufferline sub-maps work instantly")
end)

print("════════════════════════════════════════════════════════════════")
print(string.format("  RESULTS: %d Passed, %d Failed", passed, failed))
print("════════════════════════════════════════════════════════════════")

if failed > 0 then
    vim.cmd("cquit 1")
else
    print("  ALL VERIFICATIONS SUCCEEDED!")
    vim.cmd("qall!")
end
