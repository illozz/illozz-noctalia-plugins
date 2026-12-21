--!nonstrict

-- SPDX-FileCopyrightText: 2026 illozz
-- SPDX-License-Identifier: GPL-3.0-only
--
-- Formatting helpers for the Modern Clock Noctalia desktop widget, a modified
-- port of the KDE Plasma "Modern Clock" widget by Prayag Jain
-- (https://github.com/Prayag2/kde_modernclock).

local M = {}

-- KDE's Modern Clock uses Qt date format strings (for example "dd MMM yyyy").
-- Noctalia's formatTime() uses strftime tokens, so translate the common Qt
-- date and time tokens before handing the pattern to the host. Patterns that
-- already contain strftime tokens ("%d") or a chrono field ("{:%d}") pass
-- through unchanged.
local QT_TOKENS = {
  { "dddd", "%A" },
  { "ddd", "%a" },
  { "dd", "%d" },
  { "d", "%-d" },
  { "MMMM", "%B" },
  { "MMM", "%b" },
  { "MM", "%m" },
  { "M", "%-m" },
  { "yyyy", "%Y" },
  { "yy", "%y" },
  { "HH", "%H" },
  { "H", "%-H" },
  { "hh", "%I" },
  { "h", "%-I" },
  { "mm", "%M" },
  { "m", "%-M" },
  { "ss", "%S" },
  { "s", "%-S" },
  { "AP", "%p" },
  { "ap", "%P" },
  { "A", "%p" },
  { "a", "%P" },
}

local function escape_literal(text)
  return (text:gsub("%%", "%%%%"))
end

function M.qt_to_strftime(pattern)
  if type(pattern) ~= "string" then
    return ""
  end
  if pattern:find("%%") ~= nil or pattern:find("{:", 1, true) ~= nil then
    return pattern
  end

  local out = {}
  local index = 1
  local length = #pattern
  while index <= length do
    local char = pattern:sub(index, index)
    if char == "'" then
      -- Qt quotes literal text between single quotes; '' is one apostrophe.
      index = index + 1
      while index <= length do
        local quoted = pattern:sub(index, index)
        if quoted == "'" then
          if pattern:sub(index + 1, index + 1) == "'" then
            out[#out + 1] = "'"
            index = index + 2
          else
            index = index + 1
            break
          end
        else
          out[#out + 1] = escape_literal(quoted)
          index = index + 1
        end
      end
    else
      local matched = false
      for _, entry in ipairs(QT_TOKENS) do
        local token = entry[1]
        if pattern:sub(index, index + #token - 1) == token then
          out[#out + 1] = entry[2]
          index = index + #token
          matched = true
          break
        end
      end
      if not matched then
        out[#out + 1] = escape_literal(char)
        index = index + 1
      end
    end
  end
  return table.concat(out)
end

-- Split a UTF-8 string into display characters. Noctalia's label has no
-- letter-spacing prop, so spaced lines are built from one label per character.
function M.split_chars(text)
  local chars = {}
  for character in string.gmatch(text, "[%z\1-\127\194-\244][\128-\191]*") do
    chars[#chars + 1] = character
  end
  return chars
end

function M.time_text(now, use_24_hour)
  if use_24_hour then
    return noctalia.formatTime("%H:%M", now)
  end
  return noctalia.formatTime("%I:%M %p", now)
end

function M.date_text(now, date_format)
  local pattern = date_format
  if type(pattern) ~= "string" or pattern == "" then
    pattern = "dd MMM yyyy"
  end
  local text = noctalia.formatTime(M.qt_to_strftime(pattern), now)
  return string.upper(text)
end

function M.day_text(now)
  return string.upper(noctalia.formatTime("%A", now))
end

return M
