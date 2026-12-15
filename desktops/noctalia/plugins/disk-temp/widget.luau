-- Shows the hottest drive; the tooltip lists them all. Reads hwmon directly:
-- "nvme" for NVMe, "drivetemp" for SATA (needs that kernel module loaded).
-- hwmon numbers change between boots, so drives are looked up by name each time.

local MAX_HWMON = 32
local HOT = 70 -- °C; turns red

local function read(path)
  local s = noctalia.readFile(path)
  return s and s:match("^%s*(.-)%s*$")
end

function update()
  noctalia.setUpdateInterval(5000)

  local hottest
  local rows = {}
  for i = 0, MAX_HWMON - 1 do
    local dir = "/sys/class/hwmon/hwmon" .. i
    local name = noctalia.fileExists(dir .. "/name") and read(dir .. "/name")
    if name == "nvme" or name == "drivetemp" then
      local milli = tonumber(read(dir .. "/temp1_input"))
      if milli then
        local temp = math.floor(milli / 1000 + 0.5)
        hottest = math.max(hottest or temp, temp)
        table.insert(rows, { key = read(dir .. "/device/model") or name, value = temp .. "°C" })
      end
    end
  end

  barWidget.setVisible(hottest ~= nil)
  if not hottest then return end

  local color = hottest >= HOT and "error" or "on_surface"
  barWidget.setGlyph("server-bolt")
  barWidget.setGlyphColor(color)
  barWidget.setColor(color)
  barWidget.setText(hottest .. "°C")
  barWidget.setTooltip(rows)
end
