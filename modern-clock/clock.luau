--!nonstrict

-- SPDX-FileCopyrightText: 2024 Prayag Jain <prayagjain2@gmail.com>
-- SPDX-FileCopyrightText: 2026 illozz
-- SPDX-License-Identifier: GPL-3.0-only
--
-- Modern Clock desktop widget for Noctalia Shell.
-- Modified port of the KDE Plasma "Modern Clock" widget by Prayag Jain
-- (https://github.com/Prayag2/kde_modernclock), adapted 2026-12-21.
-- This file is part of a modified version of the original GPL-3.0-only work.

local format = require("./lib/format.luau")

-- Resolve bundled fonts through Noctalia's plugin directory as well: when the
-- plugin is loaded from a materialized source, relative paths can fail to
-- resolve in the host's font loader.
local function load_bundled_font(relative_path)
  local family = noctalia.loadFont(relative_path)
  if family ~= nil then
    return family
  end
  if type(noctalia.pluginDir) == "function" then
    local plugin_dir = noctalia.pluginDir()
    if plugin_dir ~= nil then
      family = noctalia.loadFont(plugin_dir .. "/" .. relative_path)
      if family ~= nil then
        return family
      end
    end
  end
  return nil
end

local anurati = load_bundled_font("fonts/Anurati.otf") or "sans-serif"
local poppins = load_bundled_font("fonts/Poppins.ttf") or "sans-serif"

local DEFAULT_DAY_COLOR = "#FFFFFF"
local DEFAULT_DATE_COLOR = "#FFFFFF"
local DEFAULT_TIME_COLOR = "#FFFFFF"

local last_key = nil

local function config(key, fallback)
  local value = noctalia.getConfig(key)
  if value == nil then
    return fallback
  end
  return value
end

local function font_size(key, fallback)
  local value = tonumber(config(key, fallback)) or fallback
  return math.max(1, math.floor(value + 0.5))
end

local function letter_spacing(key, fallback)
  local value = tonumber(config(key, fallback)) or fallback
  return math.max(0, math.floor(value + 0.5))
end

local function spaced_label(key, text, size, color, family, spacing)
  if spacing <= 0 or #text == 0 then
    return ui.label({
      key = key,
      text = text,
      fontSize = size,
      color = color,
      fontFamily = family,
      fontWeight = "normal",
      baseline = "inkCentered",
      maxLines = 1,
      textAlign = "center",
    })
  end

  local characters = format.split_chars(text)
  local children = {}
  for index, character in ipairs(characters) do
    children[#children + 1] = ui.label({
      key = key .. "-char-" .. tostring(index),
      text = character,
      fontSize = size,
      color = color,
      fontFamily = family,
      fontWeight = "normal",
      baseline = "inkCentered",
      maxLines = 1,
      textAlign = "center",
    })
  end
  return ui.row({
    key = key,
    gap = spacing,
    align = "center",
    justify = "center",
  }, children)
end

local function render()
  local now = os.time()

  local show_day = config("show_day", true) ~= false
  local show_date = config("show_date", true) ~= false
  local show_time = config("show_time", true) ~= false

  local day_font_size = font_size("day_font_size", 72)
  local day_letter_spacing = letter_spacing("day_letter_spacing", 17)
  local day_color = config("day_font_color", DEFAULT_DAY_COLOR)

  local date_font_size = font_size("date_font_size", 19)
  local date_letter_spacing = letter_spacing("date_letter_spacing", 3)
  local date_color = config("date_font_color", DEFAULT_DATE_COLOR)
  local date_format = config("date_format", "dd MMM yyyy")

  local time_font_size = font_size("time_font_size", 19)
  local time_letter_spacing = letter_spacing("time_letter_spacing", 3)
  local time_color = config("time_font_color", DEFAULT_TIME_COLOR)
  local use_24_hour = config("use_24_hour_format", true) ~= false
  local time_character = config("time_character", "-")
  if type(time_character) ~= "string" then
    time_character = "-"
  end

  local day_text = show_day and format.day_text(now) or ""
  local date_text = show_date and format.date_text(now, date_format) or ""
  local time_text = ""
  if show_time then
    time_text = format.time_text(now, use_24_hour)
    if time_character ~= "" then
      time_text = time_character .. " " .. time_text .. " " .. time_character
    end
  end

  -- The host calls update() every second so the minute change is picked up
  -- promptly. Re-render only when one of the displayed values changed.
  local key = table.concat({
    day_text,
    date_text,
    time_text,
    tostring(show_day),
    tostring(show_date),
    tostring(show_time),
    tostring(day_font_size),
    tostring(day_letter_spacing),
    tostring(day_color),
    tostring(date_font_size),
    tostring(date_letter_spacing),
    tostring(date_color),
    tostring(time_font_size),
    tostring(time_letter_spacing),
    tostring(time_color),
  }, "|")
  if key == last_key then
    return
  end
  last_key = key

  local children = {}
  if show_day then
    children[#children + 1] = spaced_label(
      "day",
      day_text,
      day_font_size,
      day_color,
      anurati,
      day_letter_spacing
    )
  end
  if show_date then
    children[#children + 1] = spaced_label(
      "date",
      date_text,
      date_font_size,
      date_color,
      poppins,
      date_letter_spacing
    )
  end
  if show_time then
    children[#children + 1] = spaced_label(
      "time",
      time_text,
      time_font_size,
      time_color,
      poppins,
      time_letter_spacing
    )
  end

  desktopWidget.render(ui.column({
    key = "modern-clock",
    align = "center",
    gap = 5,
  }, children))
end

function update()
  render()
end

noctalia.setUpdateInterval(1000)
update()
