--!nonstrict

-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 LinuxGamerLife
-- Copyright (C) 2026 illozz (optional clock)

-- Compact weather bar widget: current glyph, temperature, optional condition
-- and optional clock.

local clock = require("./lib/clock.luau")
local config = require("./lib/config.luau")
local format = require("./lib/format.luau")
local wmo = require("./lib/wmo.luau")

local PLUGIN_ID = "illozz/weather-time"
local PANEL_ID = PLUGIN_ID .. ":setup"

local cfg = config.bar()
local service_cfg = config.service()
local current = noctalia.state.get("weather_time")

local function tr(key, fallback, subst)
  local text = noctalia.tr(key, subst)
  return (text ~= nil and text ~= key) and text or fallback
end

local function glyph_name()
  if current ~= nil and type(current.current) == "table" then
    return wmo.glyph(current.current.code, current.current.is_day)
  end
  return cfg.glyph or "weather-cloud"
end

local function temperature_text()
  if current == nil or type(current.current) ~= "table" then
    return format.DASH
  end
  local value = format.temperature(current.current.temp_c, service_cfg.units)
  if value == nil then
    return format.DASH
  end
  return string.format("%d°", math.floor(value + 0.5))
end

local function condition_text()
  if current == nil or type(current.current) ~= "table" then
    return nil
  end
  local key = current.current.condition_key or wmo.condition_key(current.current.code)
  local text = tr(key, nil)
  if text == nil then
    return nil
  end
  return text
end

local function render()
  local vertical = barWidget.isVertical()
  local container = vertical and ui.column or ui.row
  -- A vertical bar is only as thick as the bar. Keep at most one text value
  -- besides the glyph, and never add the long condition text there.
  local show_weather_values = not vertical or not cfg.show_bar_clock
  local children = {
    ui.glyph({
      key = "bar-glyph",
      name = glyph_name(),
      size = 14,
      color = "on_surface",
    }),
  }
  if show_weather_values and cfg.show_temperature and current ~= nil and type(current.current) == "table" then
    table.insert(children, ui.label({
      key = "bar-temp",
      text = temperature_text(),
      fontSize = 11,
      fontWeight = "semibold",
      color = "on_surface",
      maxLines = 1,
    }))
  end
  if not vertical and show_weather_values and cfg.show_condition then
    local text = condition_text()
    if text ~= nil then
      table.insert(children, ui.label({
        key = "bar-condition",
        text = text,
        fontSize = 11,
        color = "on_surface_variant",
        maxLines = 1,
      }))
    end
  end
  if cfg.show_bar_clock then
    table.insert(children, ui.label({
      key = "bar-time",
      text = clock.time_text(clock.timezone(current), os.time()),
      fontSize = 11,
      fontWeight = "semibold",
      color = "on_surface",
      maxLines = 1,
    }))
  end
  barWidget.render(container({ key = "bar-root", gap = 5, align = "center" }, children))
end

function onClick()
  if type(noctalia.togglePanel) == "function" then
    noctalia.togglePanel(PANEL_ID)
  end
end

function onRightClick()
  local value = tonumber(noctalia.state.get("weather_time_refresh_seq")) or 0
  noctalia.state.set("weather_time_refresh_seq", value + 1)
  noctalia.notify(tr("meta.name", "Weather"), tr("status.refreshing", "Refreshing weather now"))
end

function update()
  render()
end

noctalia.setUpdateInterval(cfg.show_bar_clock and 1000 or 30000)
noctalia.state.watch("weather_time", function(value)
  current = value
  render()
end)
render()
