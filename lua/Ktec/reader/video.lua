-- ─────────────────────────────────────────────────────────────────────────────
-- Ktec: Video Inspector, Thumbnail Extractor & MPV Playback Backend
-- ─────────────────────────────────────────────────────────────────────────────

local core = require("Ktec.reader.init")

local M = {}

--- Format seconds into HH:MM:SS or MM:SS
--- @param total_secs number
--- @return string
local function format_duration(total_secs)
    if not total_secs or total_secs <= 0 then return "Unknown" end
    local s = math.floor(total_secs)
    local hrs = math.floor(s / 3600)
    local mins = math.floor((s % 3600) / 60)
    local secs = s % 60
    if hrs > 0 then
        return string.format("%02d:%02d:%02d", hrs, mins, secs)
    else
        return string.format("%02d:%02d", mins, secs)
    end
end

--- Calculate aspect ratio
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

--- Extract full video and audio metadata using ffprobe
--- @param filepath string
--- @param cb function (err, meta)
function M.get_metadata(filepath, cb)
    if not filepath or filepath == "" or vim.fn.filereadable(filepath) ~= 1 then
        cb("Video file not found or unreadable: " .. tostring(filepath), nil)
        return
    end

    local size_bytes = vim.fn.getfsize(filepath)
    local size_str = string.format("%.2f MB", math.max(0, size_bytes) / (1024 * 1024))

    if vim.fn.executable("ffprobe") ~= 1 then
        cb(nil, {
            duration = "Unknown",
            width = 0,
            height = 0,
            aspect = "N/A",
            video_codec = "Unknown",
            audio_codec = "Unknown",
            fps = "Unknown",
            bitrate = "Unknown",
            size = size_str,
            filepath = filepath,
        })
        return
    end

    -- Run ffprobe to get comprehensive format and stream info
    local args = {
        "ffprobe",
        "-v", "error",
        "-show_entries", "format=duration,bit_rate:stream=codec_type,codec_name,width,height,r_frame_rate,sample_rate,channels",
        "-of", "default=noprint_wrappers=1",
        filepath,
    }

    vim.system(args, { text = true }, function(res)
        vim.schedule(function()
            local duration_val = 0
            local bitrate_val = 0
            local v_codec = "Unknown"
            local a_codec = "None"
            local width = 0
            local height = 0
            local fps = "Unknown"
            local sample_rate = ""
            local channels = ""

            if res.code == 0 and res.stdout then
                for line in res.stdout:gmatch("[^\r\n]+") do
                    local k, v = line:match("^([^=]+)=(.*)$")
                    if k and v then
                        if k == "duration" then
                            duration_val = tonumber(v) or 0
                        elseif k == "bit_rate" then
                            bitrate_val = tonumber(v) or 0
                        elseif k == "width" and width == 0 then
                            width = tonumber(v) or 0
                        elseif k == "height" and height == 0 then
                            height = tonumber(v) or 0
                        elseif k == "codec_name" then
                            if v_codec == "Unknown" then
                                v_codec = v:upper()
                            elseif a_codec == "None" then
                                a_codec = v:upper()
                            end
                        elseif k == "r_frame_rate" and fps == "Unknown" then
                            local num, den = v:match("^(%d+)/(%d+)$")
                            if num and den and tonumber(den) > 0 then
                                fps = string.format("%.2f", tonumber(num) / tonumber(den))
                            else
                                fps = v
                            end
                        elseif k == "sample_rate" and sample_rate == "" then
                            sample_rate = v .. " Hz"
                        elseif k == "channels" and channels == "" then
                            channels = v .. " ch"
                        end
                    end
                end
            end

            local bitrate_str = bitrate_val > 0 and string.format("%.0f kbps", bitrate_val / 1000) or "Variable"

            cb(nil, {
                duration = format_duration(duration_val),
                width = width,
                height = height,
                aspect = calculate_aspect_ratio(width, height),
                video_codec = v_codec,
                audio_codec = a_codec,
                sample_rate = sample_rate,
                channels = channels,
                fps = fps,
                bitrate = bitrate_str,
                size = size_str,
                filepath = filepath,
            })
        end)
    end)
end

--- Generate preview thumbnail image from video
--- @param filepath string
--- @param cb function (err, thumb_path)
function M.generate_thumbnail(filepath, cb)
    if vim.fn.executable("ffmpegthumbnailer") ~= 1 then
        cb(nil, nil)
        return
    end

    local hash = vim.fn.sha256(filepath):sub(1, 12)
    local out_path = "/tmp/ktec_thumb_" .. hash .. ".png"

    -- If thumbnail already exists in /tmp and is readable, reuse it
    if vim.fn.filereadable(out_path) == 1 then
        cb(nil, out_path)
        return
    end

    vim.system({ "ffmpegthumbnailer", "-i", filepath, "-o", out_path, "-s", "800", "-q", "9" }, {}, function(res)
        vim.schedule(function()
            if res.code == 0 and vim.fn.filereadable(out_path) == 1 then
                cb(nil, out_path)
            else
                cb(nil, nil)
            end
        end)
    end)
end

--- Play video file in detached MPV player
--- @param filepath string
function M.play(filepath)
    if not filepath or filepath == "" then return end
    local filename = vim.fn.fnamemodify(filepath, ":t")
    vim.notify("Launching playback for: " .. filename, vim.log.levels.INFO, { title = "Video Player" })

    if vim.fn.executable("mpv") == 1 then
        vim.fn.jobstart({ "mpv", "--geometry=65%", "--autofit=1280x720", filepath }, { detach = true })
    elseif vim.ui and vim.ui.open then
        vim.ui.open(filepath)
    else
        vim.fn.jobstart({ "xdg-open", filepath }, { detach = true })
    end
end

--- Load and render Video Inspector in buffer
--- @param buf number
--- @param filepath string
--- @param cb? function
function M.load_into_buffer(buf, filepath, cb)
    M.get_metadata(filepath, function(err, meta)
        if err then
            vim.notify(err, vim.log.levels.ERROR, { title = "Video Inspector" })
            if cb then cb(err) end
            return
        end

        M.generate_thumbnail(filepath, function(_, thumb_path)
            local filename = vim.fn.fnamemodify(filepath, ":t")
            local res_str = (meta.width > 0 and meta.height > 0)
                and string.format("%d × %d (%s)", meta.width, meta.height, meta.aspect)
                or "Unknown"

            local audio_desc = meta.audio_codec
            if meta.sample_rate ~= "" or meta.channels ~= "" then
                audio_desc = audio_desc .. " (" .. meta.channels .. ", " .. meta.sample_rate .. ")"
            end

            local lines = {
                "# 🎬 Video Inspector: " .. filename,
                "> Press `p` or `<CR>` to play video in MPV • Press `gx` or `<leader>vo` for system player • Press `q` to close",
                "---",
                "",
                "| Stream Property | Details |",
                "| :--- | :--- |",
                "| **Duration** | " .. meta.duration .. " |",
                "| **Resolution** | " .. res_str .. " |",
                "| **Video Codec** | " .. meta.video_codec .. " @ " .. meta.fps .. " fps |",
                "| **Audio Codec** | " .. audio_desc .. " |",
                "| **Bitrate** | " .. meta.bitrate .. " |",
                "| **File Size** | " .. meta.size .. " |",
                "| **File Location** | `" .. filepath .. "` |",
                "",
                "---",
                "",
                "### Video Preview Frame",
                "",
            }

            if thumb_path then
                table.insert(lines, string.format("![%s Frame](%s)", filename, thumb_path))
            else
                table.insert(lines, "> *(Thumbnail generation requires ffmpegthumbnailer)*")
            end
            table.insert(lines, "")

            vim.bo[buf].modifiable = true
            vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
            vim.bo[buf].filetype = "markdown"

            core.setup_reader_buffer(buf, filepath)

            -- Keymaps for video playback
            vim.keymap.set("n", "p", function()
                M.play(filepath)
            end, { buffer = buf, desc = "Play video in MPV" })

            vim.keymap.set("n", "<CR>", function()
                M.play(filepath)
            end, { buffer = buf, desc = "Play video in MPV" })

            vim.keymap.set("n", "y", function()
                vim.fn.setreg("+", filepath)
                vim.notify("Copied video path to clipboard: " .. filepath, vim.log.levels.INFO, { title = "Video Inspector" })
            end, { buffer = buf, desc = "Yank video path" })

            vim.notify("Loaded Video: " .. filename .. " (" .. res_str .. ", " .. meta.duration .. ")", vim.log.levels.INFO, { title = "Video Inspector" })
            if cb then cb(nil) end
        end)
    end)
end

return M
