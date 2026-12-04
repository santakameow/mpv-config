-- Original by Scheliux, Dragoner7 which was ported from Ruin0x11
-- Adapted to webp by DonCanjas

-- Create animated webps with mpv
-- Requires ffmpeg.
-- Adapted from https://github.com/Scheliux/mpv-gif-generator
-- Usage: "w" to set start frame, "W" to set end frame, "Ctrl+w" to create.

--  Note:
--     Requires FFmpeg in PATH or a custom ffmpeg_path in script-opts/webp.conf.
--  Note:
--     A small circle at the top-right corner is a sign that creat is happenning now.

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


local fps

-- Check for invalid fps values
-- Can you believe Lua doesn't have a proper ternary operator in the year of our lord 2020?
if options.fps ~= nil and options.fps >= 1 and options.fps < 30 then
    fps = options.fps
else
    fps = 15
end

-- Set this to the filters to pass into ffmpeg's -vf option.
-- filters="fps=24,scale=320:-1:flags=spline"
local filters = string.format("fps=%s,scale='trunc(ih*dar/2)*2:trunc(ih/2)*2':flags=spline,setsar=1/1,scale=%s:-1:flags=spline",
    fps, options.rez)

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

start_time = -1
end_time = -1

function make_webp_with_subtitles()
    make_webp_internal(true)
end

function make_webp()
    make_webp_internal(false)
end

function table_length(t)
    local count = 0
    for _ in pairs(t) do count = count + 1 end
    return count
end

function make_webp_internal(burn_subtitles)
    local start_time_l = start_time
    local end_time_l = end_time
    if start_time_l == -1 or end_time_l == -1 or start_time_l >= end_time_l then
        mp.osd_message("Invalid start/end time.")
        return
    end

    msg.info("Creating webP.")
    mp.osd_message("Creating webP.")

    -- shell escape
    function esc_for_sub(s)
        s = string.gsub(s, [[\]], [[/]])
        s = string.gsub(s, '"', '"\\""')
        s = string.gsub(s, ":", [[\\:]])
        s = string.gsub(s, "'", [[\\']])
        s = string.gsub(s, "%[", "\\%[")
        s = string.gsub(s, "%]", "\\%]")
        return s
    end

    local pathname = mp.get_property("path", "")
    local trim_filters = filters

    local position = start_time_l
    local duration = end_time_l - start_time_l

    if burn_subtitles then
        -- Determine currently active sub track

        local i = 0
        local tracks_count = mp.get_property_number("track-list/count")
        local subs_array = {}

        -- check for subtitle tracks

        while i < tracks_count do
            local type = mp.get_property(string.format("track-list/%d/type", i))
            local selected = mp.get_property(string.format("track-list/%d/selected", i))
            local external = mp.get_property(string.format("track-list/%d/external", i))

            -- if it's a sub track, save it

            if type == "sub" then
                local length = table_length(subs_array)
                if selected == "yes" and external == "yes" then
                    msg.info("Error: external subtitles have been selected")
                    mp.osd_message("Error: external subtitles have been selected", 2)
                    return
                else
                    subs_array[length] = selected == "yes"
                end
            end
            i = i + 1
        end

        if table_length(subs_array) > 0 then
            local correct_track = 0

            -- iterate through saved subtitle tracks until the correct one is found

            for index, is_selected in pairs(subs_array) do
                if (is_selected) then
                    correct_track = index
                end
            end

            trim_filters = trim_filters .. string.format(",subtitles='%s':si=%s", esc_for_sub(pathname), correct_track)
        end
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
        if not file_exists(fn) then
            webpname = fn
            break
        end
    end
    if not webpname then
        mp.osd_message('No available filenames!')
        return
    end

    local args = {
        options.ffmpeg_path,
        '-y',
        '-hide_banner',
        '-loglevel', 'error',
        '-ss', tostring(position),
    }
    if burn_subtitles then
        table.insert(args, '-copyts')
    end
    local ffmpeg_args = {
        '-t', tostring(duration),
        '-i', pathname,
        '-lavfi', trim_filters,
        '-lossless', tostring(options.lossless),
        '-q:v', tostring(options.quality),
        '-compression_level', tostring(options.compression_level),
        '-loop', tostring(options.loop),
        webpname,
    }
    for _, arg in ipairs(ffmpeg_args) do
        table.insert(args, arg)
    end
    local screenx, screeny = mp.get_osd_size()
    progress_overlay.res_x = screenx
    progress_overlay.res_y = screeny
    progress_overlay.data = "{\\an9}● "
    progress_overlay:update()
    local res = mp.command_native({
        name = "subprocess",
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
        args = args,
    })
    progress_overlay:remove()
    if res.status ~= 0 then
        msg.error("Failed to create WebP: " .. (res.stderr or res.error or "unknown error"))
        mp.osd_message("Error creating webP, check console for more info.")
        return
    end
    msg.info("webP created.")
    mp.osd_message("webP created.")
end

function set_webp_start()
    start_time = mp.get_property_number("time-pos", -1)
    mp.osd_message("webP Start: " .. start_time)
end

function set_webp_end()
    end_time = mp.get_property_number("time-pos", -1)
    mp.osd_message("webP End: " .. end_time)
end

function file_exists(name)
    local f = io.open(name, "r")
    if f ~= nil then
        io.close(f)
        return true
    else
        return false
    end
end

mp.add_key_binding("w", "set_webp_start", set_webp_start)
mp.add_key_binding("W", "set_webp_end", set_webp_end)
mp.add_key_binding("Ctrl+w", "make_webp", make_webp)
mp.add_key_binding("Ctrl+W", "make_webp_with_subtitles", make_webp_with_subtitles) --only works with srt for now
