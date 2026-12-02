--[[
  Test script untuk Ui.lua + liquidglass — repo: CaptiveRiels/test (branch main)
  Paste ke executor. Sumber: GitHub Contents API (Accept raw) → bypass cache.
  Fallback: raw.githubusercontent → worker hub-key (Ui saja).
]]

local request = (syn and syn.request) or (http and http.request) or http_request or request
assert(request, "Executor tidak punya request()")

local API = "https://api.github.com/repos/CaptiveRiels/test/contents/"
local RAW = "https://raw.githubusercontent.com/CaptiveRiels/test/main/"
local WORKER = "https://hub-key.damms304-suspect321.workers.dev/library"

local function get(url, headers)
  local ok, res = pcall(request, { Url = url, Method = "GET", Headers = headers or {} })
  if ok and res and res.StatusCode == 200 and res.Body and #res.Body > 0 then return res.Body end
  return nil
end

local function fetchFile(name)
  local s = get(API .. name, { Accept = "application/vnd.github.raw" })
  if s then return s, "api" end
  s = get(RAW .. name .. "?t=" .. tostring(os.time()))
  if s then return s, "raw" end
  return nil, nil
end

-- 1) Aktifkan liquid glass handler dulu (kalau ada).
local lgSrc, lgWhere = fetchFile("liquidglass.lua")
if lgSrc then
  local ok, mod = pcall(loadstring(lgSrc)())
  if ok and type(mod) == "table" and type(mod.activate) == "function" then
    pcall(mod.activate)
    print("[test] liquidglass aktif dari:", lgWhere)
  end
else
  print("[test] liquidglass.lua tidak ditemukan (glass nonaktif)")
end

-- 2) Load Ui.lua.
local src, where = fetchFile("Ui.lua")
if not src then src = get(WORKER); where = src and "worker" or nil end
assert(src, "Gagal fetch Ui.lua")
print("[test] Ui.lua dari:", where, "(" .. #src .. " byte)")

local UILibrary = loadstring(src)()
assert(type(UILibrary) == "table" and type(UILibrary.new) == "function", "Ui.lua bukan modul M.new")

local ui = UILibrary.new({
  title = "Cubs Test",
  subtitle = "test Ui.lua + liquidglass",
  theme = "honey",
  style = "liquidglass",
  save = false,
})

local tab = ui:tab("Main")
tab:section("Inputs")
tab:toggle("Auto Sprint", false, function(v) print("toggle:", v) end)
tab:slider("Speed", 1, 100, 16, function(v) print("slider:", v) end)
tab:dropdown("Mode", {"A", "B", "C"}, "A", function(v) print("dropdown:", v) end)
tab:input("Nama", "Ketik...", function(v) print("input:", v) end)
tab:keybind("Toggle UI", "RightShift", function(v) print("keybind:", v) end)

tab:section("Display")
tab:progress("Loading", 0.4)
tab:stat("FPS", 60)
tab:colorpicker("Accent", {r = 255, g = 122, b = 26, a = 1}, function(v) print("color:", v.r, v.g, v.b) end)
local con = tab:console("Log")
con:log("init done")
con:log("ready")

tab:divider()
tab:button("Toast", function() ui:toast("Cubs", "Halo!") end)
ui:tab("Settings")

print("[test] themes:", table.concat(ui:themeList(), ","))
assert(ui:set("Speed", 75), "ui:set gagal")
assert(ui:set("Speed", 999), "ui:set clamp gagal")
print("[test] flags.Speed =", tostring(ui.flags.Speed))

ui:toast("UILibrary", "test jalan — v" .. tostring(UILibrary.version))
print("[test] OK — version:", tostring(UILibrary.version))