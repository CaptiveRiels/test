--[[
  Test Ui.lua (self-contained liquidglass) — repo: CaptiveRiels/test (main)
  Paste ke executor. Sumber: GitHub Contents API (Accept raw) → bypass cache.
]]

local request = (syn and syn.request) or (http and http.request) or http_request or request
assert(request, "Executor tidak punya request()")

local API = "https://api.github.com/repos/CaptiveRiels/test/contents/Ui.lua"
local src = request({ Url = API, Method = "GET", Headers = { Accept = "application/vnd.github.raw" } }).Body
assert(src and #src > 0, "Gagal fetch Ui.lua")
print("[test] Ui.lua (" .. #src .. " byte)")

local UILibrary = loadstring(src)()
assert(type(UILibrary) == "table" and type(UILibrary.new) == "function", "Ui.lua bukan modul M.new")

local ui = UILibrary.new({
  title = "Cubs Test",
  subtitle = "liquidglass self-contained",
  theme = "honey",
  style = "liquidglass",
  save = false,
})

local tab = ui:tab("Main")
tab:section("Inputs")
tab:toggle("Auto Sprint", false, print)
tab:slider("Speed", 1, 100, 16, print)
tab:dropdown("Mode", {"A","B","C"}, "A", print)
tab:input("Nama", "Ketik...", print)
tab:keybind("Toggle UI", "RightShift", print)
tab:section("Display")
tab:progress("Loading", 0.4)
tab:stat("FPS", 60)
tab:colorpicker("Accent", {r=255,g=122,b=26,a=1}, print)
local con = tab:console("Log")
con:log("init done")
tab:divider()
tab:button("Toast", function() ui:toast("Cubs","Halo!") end)
ui:tab("Settings")

print("[test] themes:", table.concat(ui:themeList(), ","))
assert(ui:set("Speed", 75))
assert(ui:set("Speed", 999))
print("[test] flags.Speed =", tostring(ui.flags.Speed))
print("[test] glass parts =", #workspace:GetChildren())
ui:toast("UILibrary", "v" .. tostring(UILibrary.version))
print("[test] OK — v" .. tostring(UILibrary.version))