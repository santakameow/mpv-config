-- Original by Scheliux, Dragoner7 which was ported from Ruin0x11
-- Adapted to webp by DonCanjas

-- Create animated webps with mpv
-- Configure FFmpeg, export settings and keys in script-opts/webp.conf.
-- The circle in the top-right indicates an export in progress.

local mp_options = require 'mp.options'
local msg = require 'mp.msg'
local utils = require "mp.utils"
local progress_overlay = mp.create_osd_overlay("ass-events")

local options = {
    ffmpeg_path = "ffmpeg",
    dir = "~/Pictures/screenshots/mpv",
    rez = 600,
    fps = 15,
    lossless = 0,
    quality = 90,
    compression_level = 6,
    loop = 0,
    auto_crop = false,
    key_start = "w",
    key_end = "W",
    key_export = "Ctrl+w",
    key_export_subs = "Ctrl+W",
}

mp_options.read_options(options, "webp")

-- Portable mpv builds commonly keep ffmpeg beside mpv.exe, one directory above
-- portable_config. Prefer that copy when no explicit ffmpeg_path was provided.
if options.ffmpeg_path == "ffmpeg" then
    local portable_candidates = {
        mp.command_native({ "expand-path", "~~/../ffmpeg.exe" }),
        mp.command_native({ "expand-path", "~~/../ffmpeg" }),
    }
    for _, candidate in ipairs(portable_candidates) do
        if utils.file_info(candidate) then
            options.ffmpeg_path = candidate
            break
        end
    end
end


if options.fps < 1 then options.fps = 15 end
if options.rez < 1 then options.rez = 600 end

local output_root = mp.command_native({ "expand-path", options.dir })
local is_windows = package.config:sub(1, 1) == '\\'

local function ensure_directory(directory)
    local info = utils.file_info(directory)
    if info and info.is_dir then
        return true
    end

    local args
    if is_windows then
        local literal = "'" .. directory:gsub("'", "''") .. "'"
        args = { 'powershell', '-NoProfile', '-Command',
            '[void][System.IO.Directory]::CreateDirectory(' .. literal .. ')' }
    else
        args = { 'mkdir', '-p', directory }
    end
    local res = mp.command_native({
        name = "subprocess",
        capture_stderr = true,
        playback_only = false,
        args = args,
    })
    if res.status == 0 then
        return true
    end
    msg.error("Failed to create WebP directory " .. directory .. ": " ..
        (res.stderr or res.error or "unknown error"))
    mp.osd_message("Error creating WebP directory; check console for details.")
    return false
end

local start_time, end_time = -1, -1

-- The subtitles filter parses the filename twice: first as part of the
-- filtergraph, then as an option value. Subprocess arguments bypass the shell.
local function filter_filename(path)
    local value = path:gsub("([\\':%s])", "\\%1")
    return (value:gsub("([\\',;%[%]%s])", "\\%1"))
end

local function subtitle_filter(path)
    local sid = mp.get_property_number("sid")
    local index = 0
    for _, track in ipairs(mp.get_property_native("track-list", {})) do
        if track.type == "sub" then
            if track.id == sid then
                local styled = track.codec == "ass" or track.codec == "ssa"
                if not styled and track.codec ~= "subrip" and track.codec ~= "srt" then
                    mp.osd_message("Select SRT, ASS or SSA subtitles for WebP export.")
                    return
                end
                if track.external then
                    path = track["external-filename"]
                    index = 0
                    if not path then
                        mp.osd_message("Cannot locate external subtitles.")
                        return
                    end
                end
                -- libass reads styles and attached fonts directly from the source.
                return "subtitles=filename=" .. filter_filename(path) .. ":si=" .. index, styled
            end
            -- FFmpeg's si counts only subtitle streams in the input container.
            if not track.external then index = index + 1 end
        end
    end
    mp.osd_message("Select a subtitle track first.")
end

local function run_ffmpeg(path, position, duration, loglevel, output, copyts)
    local args = { options.ffmpeg_path, "-hide_banner", "-nostats", "-loglevel", loglevel }
    if copyts then table.insert(args, "-copyts") end
    for _, arg in ipairs({ "-ss", tostring(position), "-t", tostring(duration),
                           "-i", path, "-map", "0:V:0" }) do
        table.insert(args, arg)
    end
    for _, arg in ipairs(output) do table.insert(args, arg) end
    return mp.command_native({
        name = "subprocess",
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
        args = args,
    })
end

local function detect_crop(path, position, duration, styled_subs)
    -- Accumulate one rectangle for the clip. Stay close to video black (16/255)
    -- so dark scenery isn't mistaken for a border.
    local filter = "cropdetect=limit=0.075:round=2:reset=0:skip=0"
    if styled_subs then filter = styled_subs .. "," .. filter end
    local res = run_ffmpeg(path, position, duration, "info", {
        "-vf", filter, "-f", "null", "-",
    }, styled_subs)
    local crop
    if res.status == 0 then
        for w, h, x, y in (res.stderr or ""):gmatch("crop=(%d+):(%d+):(%d+):(%d+)") do
            if tonumber(w) > 0 and tonumber(h) > 0 then
                crop = string.format("crop=%s:%s:%s:%s", w, h, x, y)
            end
        end
    end
    if not crop then msg.warn("Crop detection failed; using the full frame.") end
    return crop
end

local function make_webp_internal(burn_subtitles)
    local position, duration = start_time, end_time - start_time
    if position < 0 or duration <= 0 then
        mp.osd_message("Invalid start/end time.")
        return
    end

    local pathname = mp.get_property("path", "")
    local subtitles, styled
    if burn_subtitles then
        subtitles, styled = subtitle_filter(pathname)
        if not subtitles then return end
    end

    -- Use the video basename as the subdirectory, like %F in screenshot-template.
    local filename = mp.get_property("filename/no-ext", "video"):gsub("[/\\%c]", "_")
    if is_windows then
        filename = filename:gsub('[<>:"|?*]', "_"):gsub("[. ]+$", "")
    end
    if filename == "" or filename == "." or filename == ".." then
        filename = "video"
    end
    local output_directory = utils.join_path(output_root, filename)
    if not ensure_directory(output_directory) then
        return
    end
    local file_path = utils.join_path(output_directory, filename)

    -- increment filename independently for each export
    local webpname
    for i = 0, 999 do
        local fn = string.format('%s_%03d.webp', file_path, i)
        if not utils.file_info(fn) then
            webpname = fn
            break
        end
    end
    if not webpname then
        mp.osd_message('No available filenames!')
        return
    end

    mp.osd_message("Creating WebP.")
    progress_overlay.res_x, progress_overlay.res_y = mp.get_osd_size()
    progress_overlay.data = "{\\an9}● "
    progress_overlay:update()

    local filters = { "fps=" .. options.fps }
    -- ASS/SSA coordinates refer to the original canvas. Include the rendered
    -- text in the scan too, so lettering in the borders isn't cut off.
    if styled then table.insert(filters, subtitles) end
    if options.auto_crop then
        local crop = detect_crop(pathname, position, duration, styled and subtitles)
        if crop then table.insert(filters, crop) end
    end
    -- crop retains the source pixel aspect ratio. Use the resulting display
    -- aspect ratio to size the square-pixel WebP without stretching it.
    table.insert(filters, "scale=" .. options.rez .. ":round(ow/dar):flags=spline")
    table.insert(filters, "setsar=1")
    if subtitles then
        -- Let SRT reflow onto the final canvas before resetting timestamps.
        if not styled then table.insert(filters, subtitles) end
        table.insert(filters, "setpts=PTS-STARTPTS")
    end

    local res = run_ffmpeg(pathname, position, duration, "error", {
        "-n", "-vf", table.concat(filters, ","),
        "-lossless", tostring(options.lossless),
        "-q:v", tostring(options.quality),
        "-compression_level", tostring(options.compression_level),
        "-loop", tostring(options.loop),
        webpname,
    }, burn_subtitles)
    progress_overlay:remove()
    if res.status ~= 0 then
        msg.error("Failed to create WebP: " .. (res.stderr or res.error or "unknown error"))
        mp.osd_message("Error creating webP, check console for more info.")
        return
    end
    msg.info("webP created.")
    mp.osd_message("webP created.")
end

local function set_webp_start()
    start_time = mp.get_property_number("time-pos", -1)
    mp.osd_message("webP Start: " .. start_time)
end

local function set_webp_end()
    end_time = mp.get_property_number("time-pos", -1)
    mp.osd_message("webP End: " .. end_time)
end

mp.add_key_binding(options.key_start, "set_webp_start", set_webp_start)
mp.add_key_binding(options.key_end, "set_webp_end", set_webp_end)
mp.add_key_binding(options.key_export, "make_webp", function() make_webp_internal(false) end)
mp.add_key_binding(options.key_export_subs, "make_webp_with_subtitles", function() make_webp_internal(true) end)
