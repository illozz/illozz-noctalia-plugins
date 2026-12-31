--!nonstrict

-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 LinuxGamerLife
-- Copyright (C) 2026 illozz (KineticWE startup visibility workaround)

-- Weather service entry. The implementation lives in lib/service.luau.

local service = require("./lib/service.luau")

-- KineticWE 5.8.0 puts its wallpaper and desktop-widget surfaces on the same
-- bottom layer. During startup the wallpaper is created after the widgets, so
-- it covers them until something recreates the widget surfaces (for example
-- opening and closing the desktop editor). Hide/show rebuilds the host widget
-- instances once, after the wallpaper exists, which restores the proper
-- stacking order. Remove this workaround once KineticWE fixes its startup
-- layer ordering.
local function fix_kineticwe_startup_stacking()
  if type(noctalia.getenv) ~= "function" or type(noctalia.runAsync) ~= "function" then
    return
  end
  local desktop = noctalia.getenv("XDG_CURRENT_DESKTOP")
  if type(desktop) ~= "string" or not string.lower(desktop):find("kinetic", 1, true) then
    return
  end
  if type(noctalia.commandExists) == "function" and not noctalia.commandExists("noctalia-kwe") then
    return
  end

  noctalia.runAsync([[
sleep 1
if [ "$(noctalia-kwe msg config-get desktop_widgets.enabled 2>/dev/null)" = "true" ]; then
  noctalia-kwe msg desktop-widgets-hide >/dev/null 2>&1
  sleep 0.05
  noctalia-kwe msg desktop-widgets-show >/dev/null 2>&1
fi
]])
end

fix_kineticwe_startup_stacking()
service.start()

function update()
  service.update()
end

function onConfigChanged()
  service.configChanged()
end

function onIpc(event, _payload)
  service.ipc(event)
end

function onExit(_signal, _reason)
  service.stop()
end
