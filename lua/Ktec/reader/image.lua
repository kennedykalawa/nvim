-- ─────────────────────────────────────────────────────────────────────────────
-- Ktec: Image Viewer & Metadata Engine
-- ─────────────────────────────────────────────────────────────────────────────

local core = require("Ktec.reader.init")

local M = {}

--- Calculate simplified aspect ratio from width and height
--- @param w number
--- @param h number
--- @return string
local function calculate_aspect_ratio(w, h)
    if not w or not h or w <= 0 or h <= 0 then return "N/A" end
    local function gcd(a, b)
        while b ~= 0 do
            a, b = b, a % b
        end
        return a
    end
    local d = gcd(w, h)
    local sw = math.floor(w / d)
    local sh = math.floor(h / d)
    if sw > 21 or sh > 21 then
        return string.format("%.2f:1", w / h)
    end
    return string.format("%d:%d", sw, sh)
end

--- Extract metadata from image file
--- @param filepath string
--- @param cb function (err, meta)
function M.get_metadata(filepath, cb)
    if not filepath or filepath == "" or vim.fn.filereadable(filepath) ~= 1 then
        cb("Image file not found: " .. tostring(filepath), nil)
        return
    end

    if vim.fn.executable("magick") == 1 then
        vim.system({ "magick", "identify", "-format", "%w|%h|%m|%b|%[colorspace]", filepath }, { text = true }, function(res)
            vim.schedule(function()
                if res.code == 0 and res.stdout and res.stdout ~= "" then
                    local parts = vim.split(vim.trim(res.stdout), "|", { plain = true })
                    local w = tonumber(parts[1]) or 0
                    local h = tonumber(parts[2]) or 0
                    local format = parts[3] or "UNKNOWN"
                    local size = parts[4] or "unknown"
                    local colorspace = parts[5] or "sRGB"

                    cb(nil, {
                        width = w,
                        height = h,
                        format = format,
                        size = size,
                        colorspace = colorspace,
                        aspect = calculate_aspect_ratio(w, h),
                        filepath = filepath,
                    })
                    return
                end
                M.fallback_metadata(filepath, cb)
            end)
        end)
    else
        M.fallback_metadata(filepath, cb)
    end
end

--- Fallback metadata extractor using file command
--- @param filepath string
--- @param cb function
function M.fallback_metadata(filepath, cb)
    local size_bytes = vim.fn.getfsize(filepath)
    local size_kb = string.format("%.1f KB", math.max(0, size_bytes) / 1024)

    vim.system({ "file", "-b", filepath }, { text = true }, function(res)
        vim.schedule(function()
            local desc = (res.code == 0 and res.stdout) and vim.trim(res.stdout) or "Image file"
            local w = tonumber(desc:match("(%d+)%s*x%s*%d+")) or 0
            local h = tonumber(desc:match("%d+%s*x%s*(%d+)")) or 0
            local ext = filepath:match("%.([^%.]+)$") or "img"

            cb(nil, {
                width = w,
                height = h,
                format = ext:upper(),
                size = size_kb,
                colorspace = "Standard",
                aspect = calculate_aspect_ratio(w, h),
                filepath = filepath,
            })
        end)
    end)
end

--- Load and render Image viewer buffer
--- @param buf number
--- @param filepath string
--- @param cb? function
function M.load_into_buffer(buf, filepath, cb)
    M.get_metadata(filepath, function(err, meta)
        if err then
            vim.notify(err, vim.log.levels.ERROR, { title = "Image Viewer" })
            if cb then cb(err) end
            return
        end

        local filename = vim.fn.fnamemodify(filepath, ":t")
        local dim_str = (meta.width > 0 and meta.height > 0)
            and string.format("%d × %d (%s)", meta.width, meta.height, meta.aspect)
            or "Vector / Scalable"

        local lines = {
            "# 🖼️ Image Viewer: " .. filename,
            "> Press `gx` or `<leader>vo` to open in external viewer • Press `q` to close",
            "---",
            "",
            "| Property | Information |",
            "| :--- | :--- |",
            "| **Dimensions** | " .. dim_str .. " |",
            "| **Format** | " .. meta.format .. " |",
            "| **File Size** | " .. meta.size .. " |",
            "| **Color Space** | " .. meta.colorspace .. " |",
            "| **Location** | `" .. filepath .. "` |",
            "",
            "---",
            "",
            "### Preview Canvas",
            "",
            string.format("![%s](%s)", filename, filepath),
            "",
        }

        vim.bo[buf].modifiable = true
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
        vim.bo[buf].filetype = "markdown"

        core.setup_reader_buffer(buf, filepath)

        -- Extra keymaps for image
        vim.keymap.set("n", "y", function()
            vim.fn.setreg("+", filepath)
            vim.notify("Copied image path to clipboard: " .. filepath, vim.log.levels.INFO, { title = "Image Viewer" })
        end, { buffer = buf, desc = "Yank image path" })

        vim.notify("Opened Image: " .. filename .. " (" .. dim_str .. ")", vim.log.levels.INFO, { title = "Image Viewer" })
        if cb then cb(nil) end
    end)
end

return M
