-- From the repository root: lua tests/fpv_320x240.lua (Lua 5.3).
-- Exercise the public widget callbacks with CRSF samples and a mock display.
LCD_W, LCD_H, VALUE = 320, 240, 1
SMLSIZE, STDSIZE, MIDSIZE, DBLSIZE, BOLD = 256, 0, 512, 768, 1024
BLACK, WHITE, CENTER, RIGHT = 0, 1, 2048, 4096
local now, name, link = 0, "SEEK5", true
local data = {
  FM = "ACRO*", RQly = 100, ["1RSS"] = -63, RxBt = 25.2, Curr = 1,
  Sats = 0, GPS = {lat = 0, lon = 0}, GSpd = 0, Capa = 978,
  RFMD = 27, TPWR = 25, ["tx-voltage"] = 8.004
}
local old, text, modules = {}, {}, 0
function getTime() return now end
function getDateTime() return {hour = 14, min = 32} end
model = { getInfo = function() return {name = name} end }
function getFieldInfo(k) if data[k] ~= nil then return {id = k} end end
function getValue(k) return (link or k == "tx-voltage") and data[k] or 0 end
function getSourceValue(k)
  return data[k], link and not old[k], false -- current but slower than 320 ms
end
lcd = {
  RGB = function() return 0 end, drawRectangle = function() end,
  clear = function() text, modules = {}, 0 end,
  drawFilledRectangle = function(x, y, w, h, color)
    if x >= 217 and y >= 38 and y < 137 and h == 3 and color == BLACK then
      modules = modules + 1
    end
  end,
  sizeText = function(s, f)
    return #s * (f == MIDSIZE and 9 or 6), f == MIDSIZE and 20 or 14
  end,
  drawText = function(x, y, s) text[s] = true end
}
local widget = dofile("WIDGETS/GPSQR/main.lua")
local w = widget.create({x = 0, y = 0, w = 320, h = 240}, {Cells = 0})
local function frame(t, ...)
  now = t
  widget.refresh(w)
  for _, s in ipairs({...}) do assert(text[s], "Missing " .. s .. " at " .. t) end
end
local function background(t) now = t; widget.background(w) end
background(0)
frame(1000, "NO FIX", "FIX 00:10", "4.20 V", "CELL VOLTAGE", "MIN CELL",
      "MAX POWER", "MAX SPEED", "SATELLITES", "MIN LQ", "--")
data.Sats, data.GPS = 5, {lat = 48.85837, lon = 2.294481}
background(4000)
data.Sats = 24
background(4200)
data.FM, data.RxBt, data.Curr, data.RQly, data.GSpd = "ACRO", 20, 92.1, 92, 147
background(5000)
data.RxBt, data.Curr, data.RQly, data.GSpd = 19.68, 5, 100, 25
background(6000)
link = false
frame(8000, "FIX 00:42", "3.28 V", "1842 W", "147 km/h", "92 %")
link = true
data.RxBt, data.Curr, data.GSpd = 23.04, 130, 300
old.Curr, old.GSpd = true, true
frame(10000, "1842 W", "147 km/h")
old = {}
data.Curr, data.GSpd = 1, 0
background(27199)
data.FM, data.Curr, data.GSpd = "ACRO*", 1, 0
background(27200)
for i = 1, 200 do frame(27200 + i) end
frame(27500, "DISARMED", "03:42", "3.84 V", "3.28 V", "1842 W", "147 km/h",
      "FIX 00:42", "24", "92 %", "48.858370", "2.294481")
assert(modules > 50, "Expected QR modules")
data.FM, data.RQly, data.GSpd = "ACRO", 99, 12
frame(27600, "3.84 V", "23 W", "99 %", "12 km/h", "FIX 00:42")
assert(not text["3.28 V"] and not text["1842 W"])
data.FM = "ACRO*"
background(27700)
link = false
background(27800)
link = true
data.RxBt, data.Sats, data.GPS = 16.8, 0, {lat = 0, lon = 0}
frame(30000, "FIX 00:00", "4.20 V", "23 W")
name = "Whoop"
data.FM, data.RxBt, data.Curr, data.GPS, data.Sats = "ACRO", 4.1, nil, nil, nil
frame(31000, "NO GPS", "FIX --:--", "4.10 V", "99 %")
assert(not text["23 W"] and not text["12 km/h"] and modules == 0)
widget.update(w, {Cells = 6})
data.RxBt, data.Curr = 21, 12
frame(31500, "3.50 V", "252 W")
getSourceValue = nil
data.RxBt = 20.4
frame(32000, "3.40 V")
print("FPV flight, first lock, pack, link, QR and model checks passed")

-- Other displays still use the navigation dashboard.
for _, panel in ipairs({{480, 272}, {480, 320}, {800, 480}}) do
  LCD_W, LCD_H = panel[1], panel[2]
  widget = dofile("WIDGETS/GPSQR/main.lua")
  assert(#widget.options == 0)
  w = widget.create({x = 0, y = 0, w = LCD_W, h = LCD_H}, {})
  frame(33000, "TRIP", "HEADING")
  assert(not text["CELL VOLTAGE"])
end
print("Large-panel smoke checks passed")
