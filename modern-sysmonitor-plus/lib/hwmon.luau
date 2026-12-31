--!nonstrict

-- SPDX-License-Identifier: GPL-3.0-or-later
-- Copyright (C) 2026 Joao Gabriel Medeiros
-- Copyright (C) 2026 UnsaidSpeech
-- Copyright (C) 2026 LinuxGamerLife

-- sysfs/hwmon helpers. Every read is defensive: a missing sensor is nil, not 0.
--
-- Noctalia gives each plugin callback a 25 ms CPU budget. Scanning every hwmon
-- chip for temperatures and fans on every poll spends most of that budget on
-- host calls alone. Discovery therefore runs once (see M.discover) and caches
-- the chosen sensor paths; a normal poll reads only the active CPU temperature
-- group and one fan path.

local M = {}

local HWMON_ROOT = "/sys/class/hwmon"
local THERMAL_ROOT = "/sys/class/thermal"

local CPU_CHIPS = {
  coretemp = true,
  k10temp = true,
  zenpower = true,
  cpu_thermal = true,
  soc_thermal = true,
}

local GPU_CHIPS = {
  amdgpu = true,
  radeon = true,
  nouveau = true,
  nvidia = true,
}

-- Labels that identify a package/die sensor rather than one individual core.
local PACKAGE_LABELS = {
  "package",
  "tctl",
  "tdie",
  "tccd",
  "cpu",
}

local cache = nil

function M.list(path)
  local entries = noctalia.listDir(path)
  if type(entries) ~= "table" then
    return {}
  end
  return entries
end

function M.read_text(path)
  local text = noctalia.readFile(path)
  if type(text) ~= "string" then
    return nil
  end
  return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

function M.read_number(path)
  local text = M.read_text(path)
  if text == nil or text == "" then
    return nil
  end
  local match = text:match("%-?%d+%.?%d*")
  return match and tonumber(match) or nil
end

local function valid_celsius(value)
  return value ~= nil and value > 1 and value < 150
end

-- hwmon directories appear either directly below a device (NVMe exposes
-- device/hwmon1) or in a device/hwmon/ directory (amdgpu). Accept both.
function M.first_hwmon(base)
  for _, entry in ipairs(M.list(base)) do
    if entry:match("^hwmon%d+$") then
      return base .. "/" .. entry
    end
  end
  for _, entry in ipairs(M.list(base .. "/hwmon")) do
    if entry:match("^hwmon%d+$") then
      return base .. "/hwmon/" .. entry
    end
  end
  return nil
end

function M.is_gpu(name, path)
  if name and GPU_CHIPS[name] then
    return true
  end
  local class = M.read_text(path .. "/device/class")
  return class ~= nil and class:sub(1, 4) == "0x03"
end

local function is_package_label(label)
  if label == "" then
    return false
  end
  for _, needle in ipairs(PACKAGE_LABELS) do
    if label:find(needle, 1, true) then
      return true
    end
  end
  return false
end

-- One full topology scan. Static chip names, labels and file lists are read
-- once; dynamic values are read by the poll functions below.
local function discover()
  local state = {
    discovered_at = os.time(),
    cpu_primary = {},
    cpu_other = {},
    fallback = {},
    thermal = {},
    fan_chips = {},
    disks = {},
  }

  for _, entry in ipairs(M.list(HWMON_ROOT)) do
    local base = HWMON_ROOT .. "/" .. entry
    local name = M.read_text(base .. "/name")
    local files = M.list(base)
    local is_cpu = name ~= nil and CPU_CHIPS[name] == true
    local is_gpu = name ~= nil and GPU_CHIPS[name] == true
    if not is_cpu and not is_gpu then
      is_gpu = M.is_gpu(name, base)
    end

    if not is_gpu then
      local fans = {}
      for _, file in ipairs(files) do
        local number = file:match("^fan(%d+)_input$")
        if number then
          fans[#fans + 1] = tonumber(number)
        end
      end
      if #fans > 0 then
        table.sort(fans)
        local labels = {}
        for _, number in ipairs(fans) do
          labels[number] = string.lower(M.read_text(base .. "/fan" .. number .. "_label") or "")
        end
        state.fan_chips[#state.fan_chips + 1] = {
          base = base,
          name = name or entry,
          numbers = fans,
          labels = labels,
        }
      end

      if is_cpu then
        local temps = {}
        for _, file in ipairs(files) do
          local number = file:match("^temp(%d+)_input$")
          if number then
            local index = tonumber(number)
            local label = string.lower(M.read_text(base .. "/temp" .. number .. "_label") or "")
            temps[#temps + 1] = { index = index, label = label, path = base .. "/" .. file }
          end
        end
        table.sort(temps, function(a, b)
          return a.index < b.index
        end)
        for _, item in ipairs(temps) do
          state.cpu_other[#state.cpu_other + 1] = item.path
          if is_package_label(item.label) then
            state.cpu_primary[#state.cpu_primary + 1] = item.path
          end
        end
      else
        for _, file in ipairs(files) do
          if file:match("^temp%d+_input$") then
            state.fallback[#state.fallback + 1] = base .. "/" .. file
          end
        end
      end
    end
  end

  -- Prefer explicit package/die sensors on a CPU chip; fall back to every CPU
  -- temperature file, then any non-GPU chip, then a matching thermal zone.
  if #state.cpu_primary == 0 then
    state.cpu_primary = state.cpu_other
  end
  if #state.cpu_primary == 0 then
    state.cpu_primary = state.fallback
    state.fallback = {}
  end

  for _, entry in ipairs(M.list(THERMAL_ROOT)) do
    if entry:match("^thermal_zone%d+$") then
      local base = THERMAL_ROOT .. "/" .. entry
      local kind = string.lower(M.read_text(base .. "/type") or "")
      if kind:find("x86_pkg_temp", 1, true)
        or kind:find("cpu", 1, true)
        or kind:find("soc_thermal", 1, true)
        or kind:find("package", 1, true)
      then
        state.thermal[#state.thermal + 1] = base .. "/temp"
      end
    end
  end

  cache = state
  return state
end

-- Run discovery once at service start (the script-load callback has a larger
-- budget than update()).
function M.discover()
  if cache == nil then
    discover()
  end
end

-- Discard cached topology, for example when the service entry is reloaded.
function M.reset()
  cache = nil
end

local function read_group(paths)
  local best = nil
  for _, path in ipairs(paths) do
    local raw = M.read_number(path)
    if raw ~= nil then
      local celsius = raw / 1000
      if valid_celsius(celsius) and (best == nil or celsius > best) then
        best = celsius
      end
    end
  end
  return best
end

-- The cached CPU sensor chain. On Intel this reads only the `Package id`
-- sensor when present; on AMD k10temp it takes the hottest Tctl/Tdie/Tccd
-- sensor. An unlabeled CPU chip still reports the hottest of its temp inputs.
function M.cpu_temp()
  local state = cache or discover()
  local groups = { state.cpu_primary, state.cpu_other, state.fallback, state.thermal }
  for _, group in ipairs(groups) do
    local best = read_group(group)
    if best ~= nil then
      return best
    end
  end
  return nil
end

-- Find the CPU fan. number > 0 selects fan<N> on the motherboard chip with the
-- most fan inputs; 0 means automatic (a fan label containing "cpu"). A known
-- fan that reads 0 RPM is returned as 0, so the card can show a stopped fan.
function M.cpu_fan(number)
  local state = cache or discover()
  local chips = state.fan_chips
  if #chips == 0 then
    return nil
  end

  local wanted = math.floor(tonumber(number) or 0)
  if wanted > 0 then
    local main = chips[1]
    for _, chip in ipairs(chips) do
      if #chip.numbers > #main.numbers then
        main = chip
      end
    end
    return M.read_number(main.base .. "/fan" .. wanted .. "_input")
  end

  for _, chip in ipairs(chips) do
    for _, fan in ipairs(chip.numbers) do
      if (chip.labels[fan] or ""):find("cpu", 1, true) then
        local rpm = M.read_number(chip.base .. "/fan" .. fan .. "_input")
        if rpm ~= nil then
          return rpm
        end
      end
    end
  end

  return nil
end

local function disk_paths(disk)
  local state = cache or discover()
  local paths = state.disks[disk]
  if paths == nil then
    paths = {}
    local bases = {
      "/sys/class/block/" .. disk .. "/device",
      "/sys/class/block/" .. disk .. "/device/device",
    }
    for _, base in ipairs(bases) do
      local hwmon = M.first_hwmon(base)
      if hwmon then
        paths[#paths + 1] = hwmon .. "/temp1_input"
      end
    end
    if #paths == 0 then
      paths = false
    end
    state.disks[disk] = paths
  end
  return paths
end

-- A block device's own hwmon (NVMe, and SATA disks with drivetemp loaded).
-- The resolved hwmon path is cached per physical disk.
function M.disk_temp(disk)
  local paths = disk_paths(disk)
  if not paths then
    return nil
  end
  for _, path in ipairs(paths) do
    local raw = M.read_number(path)
    if raw ~= nil then
      local celsius = raw / 1000
      if valid_celsius(celsius) then
        return celsius
      end
    end
  end
  return nil
end

return M
