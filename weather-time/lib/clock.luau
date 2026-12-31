-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 LinuxGamerLife
-- Copyright (C) 2026 illozz (optional clock helpers)

-- Clock formatting shared by the desktop card and the bar widget. The clock
-- follows the saved location's timezone when one is available, otherwise the
-- host's local timezone, and uses the host's preferred time/date format.

local M = {}

function M.valid_timezone(value)
  if type(value) ~= "string" or value == "" then
    return false
  end
  if type(noctalia.isValidTimezone) == "function" then
    return noctalia.isValidTimezone(value) == true
  end
  return value:match("^[A-Za-z0-9_%+%-/]+$") ~= nil
end

function M.timezone(model)
  local tz = model and model.timezone or nil
  if M.valid_timezone(tz) then
    return tz
  end
  return nil
end

local function format_time(pattern, timestamp, timezone)
  if type(noctalia.formatTime) == "function" then
    local ok, value = pcall(noctalia.formatTime, pattern, timestamp, timezone)
    if ok and type(value) == "string" and value ~= "" then
      return value
    end
  end
  return os.date(pattern, timestamp)
end

local function time_pattern()
  if type(noctalia.timeFormat) == "function" then
    local ok, pattern = pcall(noctalia.timeFormat)
    if ok and type(pattern) == "string" and pattern ~= "" then
      return pattern
    end
  end
  return "%H:%M"
end

local function date_pattern()
  if type(noctalia.dateFormat) == "function" then
    local ok, pattern = pcall(noctalia.dateFormat)
    if ok and type(pattern) == "string" and pattern ~= "" then
      return pattern
    end
  end
  return "%A, %B %d"
end

function M.time_text(timezone, timestamp)
  return format_time(time_pattern(), timestamp or os.time(), timezone)
end

function M.date_text(timezone, timestamp)
  return format_time(date_pattern(), timestamp or os.time(), timezone)
end

function M.zone_label(model)
  if model == nil then
    return nil
  end
  if type(model.timezone_abbreviation) == "string" and model.timezone_abbreviation ~= "" then
    return model.timezone_abbreviation
  end
  if type(model.timezone) == "string" and model.timezone ~= "" then
    return model.timezone
  end
  return nil
end

return M
