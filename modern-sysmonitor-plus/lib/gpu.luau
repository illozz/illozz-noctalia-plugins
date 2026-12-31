--!nonstrict

-- SPDX-License-Identifier: GPL-3.0-or-later
-- Copyright (C) 2026 Joao Gabriel Medeiros
-- Copyright (C) 2026 UnsaidSpeech
-- Copyright (C) 2026 LinuxGamerLife

-- GPU readers: AMD through /sys/class/drm, Nvidia through nvidia-smi, and the
-- host's own system monitor as a last resort (Intel or an NVML-only setup).
--
-- The AMD reader discovers the selected card and its hwmon sensor paths once,
-- then reads a small fixed set of sysfs files per poll instead of rescanning
-- every DRM card, hwmon directory and sensor label. This keeps the poller
-- inside Noctalia's 25 ms per-callback CPU budget.

local hwmon = require("./hwmon.luau")

local M = {}

local GIB = 1024 * 1024 * 1024
local AMD_RESCAN_S = 60

local NVIDIA_FULL = "name,utilization.gpu,temperature.gpu,memory.used,memory.total,"
  .. "clocks.gr,clocks.mem,fan.speed,power.draw,power.limit"
local NVIDIA_SHORT = "name,utilization.gpu,temperature.gpu,memory.used,memory.total"

local cache = nil

local function trim(text)
  if type(text) ~= "string" then
    return ""
  end
  return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function discover()
  local state = {
    discovered_at = os.time(),
    found = false,
    device = nil,
    vram_total = 0,
    device_id = nil,
    pci_slot = nil,
    temp_items = {},
    freq_items = {},
    fan_rpm_path = nil,
    pwm_path = nil,
    pwm_max = 255,
    power_path = nil,
    power_cap_w = nil,
  }
  cache = state

  local best = nil
  local best_vram = -1
  for _, entry in ipairs(hwmon.list("/sys/class/drm")) do
    if entry:match("^card%d+$") then
      local device = "/sys/class/drm/" .. entry .. "/device"
      if trim(hwmon.read_text(device .. "/vendor") or "") == "0x1002" then
        local vram = hwmon.read_number(device .. "/mem_info_vram_total")
        if vram ~= nil and vram > best_vram then
          best = device
          best_vram = vram
        end
      end
    end
  end

  if best == nil then
    return state
  end

  state.found = true
  state.device = best
  state.vram_total = best_vram

  local device_id = trim(hwmon.read_text(best .. "/device") or "")
  if device_id ~= "" then
    state.device_id = string.lower(device_id)
  end

  local uevent = hwmon.read_text(best .. "/uevent")
  if uevent then
    local slot = uevent:match("PCI_SLOT_NAME=([^\n]+)")
    if slot then
      state.pci_slot = slot:match("(%x%x:%x%x%.%x)$") or slot
    end
  end

  local base = hwmon.first_hwmon(best)
  if base == nil then
    return state
  end

  local present = {}
  for _, file in ipairs(hwmon.list(base)) do
    present[file] = true
  end

  for index = 1, 6 do
    if present["temp" .. index .. "_input"] then
      local label = string.lower(hwmon.read_text(base .. "/temp" .. index .. "_label") or "")
      state.temp_items[#state.temp_items + 1] = {
        index = index,
        label = label,
        input = base .. "/temp" .. index .. "_input",
      }
    end
  end

  for index = 1, 4 do
    if present["freq" .. index .. "_input"] then
      local label = string.lower(hwmon.read_text(base .. "/freq" .. index .. "_label") or "")
      state.freq_items[#state.freq_items + 1] = {
        index = index,
        label = label,
        input = base .. "/freq" .. index .. "_input",
      }
    end
  end

  if present["fan1_input"] then
    state.fan_rpm_path = base .. "/fan1_input"
  end
  if present["pwm1"] then
    state.pwm_path = base .. "/pwm1"
    state.pwm_max = hwmon.read_number(base .. "/pwm1_max") or 255
  end
  if present["power1_average"] then
    state.power_path = base .. "/power1_average"
  elseif present["power1_input"] then
    state.power_path = base .. "/power1_input"
  end
  if present["power1_cap"] then
    local cap = hwmon.read_number(base .. "/power1_cap")
    if cap ~= nil and cap > 0 then
      state.power_cap_w = cap / 1e6
    end
  end

  return state
end

-- Forget cached discovery on service reload.
function M.reset()
  cache = nil
end

-- The AMD card with the most VRAM wins, so an APU does not hide a discrete
-- card. This is the same rule the KDE widget used.
function M.read_amd()
  if cache == nil then
    discover()
  end
  if not cache.found then
    -- A driver can bind after the service started; retry the cheap DRM scan
    -- once a minute instead of on every poll.
    if os.time() - cache.discovered_at >= AMD_RESCAN_S then
      discover()
    end
    if not cache.found then
      return nil
    end
  end

  local state = cache
  local device = state.device
  local total = state.vram_total
  local used = hwmon.read_number(device .. "/mem_info_vram_used") or 0
  local gpu = {
    present = true,
    vendor = "amd",
    usage = hwmon.read_number(device .. "/gpu_busy_percent") or 0,
    vram_used_gb = used / GIB,
    vram_total_gb = total / GIB,
    vram_pct = total > 0 and (used / total * 100) or 0,
  }

  if state.device_id then
    gpu.device_id = state.device_id
  end
  if state.pci_slot then
    gpu.pci_slot = state.pci_slot
  end

  local edge, junction, memory, first
  for _, item in ipairs(state.temp_items) do
    local raw = hwmon.read_number(item.input)
    if raw ~= nil then
      local celsius = raw / 1000
      if first == nil then
        first = celsius
      end
      if item.label == "edge" then
        edge = celsius
      elseif item.label == "junction" then
        junction = celsius
      elseif item.label == "mem" then
        memory = celsius
      end
    end
  end
  gpu.temp_junction = junction
  gpu.temp_mem = memory
  if edge ~= nil then
    gpu.temp_c = edge
  elseif junction ~= nil then
    gpu.temp_c = junction
  elseif first ~= nil then
    gpu.temp_c = first
  end

  -- sysfs reports Hz. Labels are sclk/mclk on amdgpu; on older filesystems the
  -- first input is the core clock and the second the memory clock.
  for _, item in ipairs(state.freq_items) do
    local raw = hwmon.read_number(item.input)
    if raw ~= nil then
      local mhz = raw / 1e6
      if item.label == "sclk" or (item.label == "" and item.index == 1) then
        gpu.clock_mhz = mhz
      elseif item.label == "mclk" or (item.label == "" and item.index == 2) then
        gpu.mem_clock_mhz = mhz
      end
    end
  end

  if state.fan_rpm_path then
    local rpm = hwmon.read_number(state.fan_rpm_path)
    if rpm ~= nil then
      gpu.fan_rpm = rpm
    end
  end
  if state.pwm_path then
    local pwm = hwmon.read_number(state.pwm_path)
    if pwm ~= nil and state.pwm_max > 0 then
      gpu.fan_pct = pwm / state.pwm_max * 100
    end
  end

  -- sysfs reports microwatts.
  if state.power_path then
    local power = hwmon.read_number(state.power_path)
    if power ~= nil then
      gpu.power_w = power / 1e6
    end
  end
  if state.power_cap_w ~= nil then
    gpu.power_cap_w = state.power_cap_w
  end

  return gpu
end

function M.nvidia_command(full)
  local fields = full and NVIDIA_FULL or NVIDIA_SHORT
  return "nvidia-smi --query-gpu=" .. fields
    .. " --format=csv,noheader,nounits 2>/dev/null"
end

function M.parse_nvidia(stdout)
  if type(stdout) ~= "string" or stdout == "" then
    return nil
  end
  local line = stdout:match("[^\n]+")
  if line == nil then
    return nil
  end

  local parts = {}
  for part in line:gmatch("([^,]+)") do
    parts[#parts + 1] = trim(part)
  end
  local offset = 0
  local name = nil
  if parts[1] ~= nil and tonumber(parts[1]) == nil then
    name = parts[1]
    offset = 1
  end
  if #parts < 4 + offset then
    return nil
  end

  local usage = tonumber(parts[1 + offset])
  local temp = tonumber(parts[2 + offset])
  local used_mib = tonumber(parts[3 + offset])
  local total_mib = tonumber(parts[4 + offset])
  if usage == nil or temp == nil or used_mib == nil or total_mib == nil then
    return nil
  end

  local gpu = {
    present = true,
    vendor = "nvidia",
    name = name,
    usage = usage,
    temp_c = temp,
    vram_used_gb = used_mib / 1024,
    vram_total_gb = total_mib / 1024,
    vram_pct = total_mib > 0 and (used_mib / total_mib * 100) or 0,
  }

  if #parts >= 9 + offset then
    gpu.clock_mhz = tonumber(parts[5 + offset])
    gpu.mem_clock_mhz = tonumber(parts[6 + offset])
    gpu.fan_pct = tonumber(parts[7 + offset])
    gpu.power_w = tonumber(parts[8 + offset])
    gpu.power_cap_w = tonumber(parts[9 + offset])
  end

  return gpu
end

-- Noctalia's host monitor can provide Intel/NVML data even when the direct
-- readers above cannot. Use it only as a fallback.
function M.read_host()
  if type(noctalia.systemStats) ~= "function" then
    return nil
  end
  local stats = noctalia.systemStats()
  if type(stats) ~= "table" or type(stats.gpu) ~= "table" then
    return nil
  end

  local source = stats.gpu
  local usage = tonumber(source.usagePercent)
  local temp = tonumber(source.tempC)
  local used = tonumber(source.vramUsedBytes)
  local total = tonumber(source.vramTotalBytes)
  if usage == nil and temp == nil and used == nil and total == nil then
    return nil
  end

  local gpu = {
    present = true,
    vendor = "host",
    usage = usage,
    temp_c = temp,
  }
  if used ~= nil and total ~= nil and total > 0 then
    gpu.vram_used_gb = used / GIB
    gpu.vram_total_gb = total / GIB
    gpu.vram_pct = used / total * 100
  elseif total ~= nil then
    gpu.vram_total_gb = total / GIB
  end
  return gpu
end

return M
